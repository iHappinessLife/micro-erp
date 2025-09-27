import relationalStore from '@ohos.data.relationalStore'
import { DatabaseManager } from '../database/DatabaseManager'
import { PurchaseOrder, PurchaseOrderItem, PurchaseOrderFormData } from '../model/DataModels'
import { AppConstants } from '../common/constants/AppConstants'
import { FormatUtils } from '../common/utils/FormatUtils'
import { BusinessError } from '../common/errors/AppError'

/**
 * 采购订单服务类
 * 负责采购订单相关的数据库操作
 */
export class PurchaseOrderService {
  private dbManager: DatabaseManager

  constructor() {
    this.dbManager = DatabaseManager.getInstance()
  }

  /**
   * 获取采购订单列表
   * @returns 采购订单列表（包含供应商信息）
   */
  async getPurchaseOrders(): Promise<PurchaseOrder[]> {
    try {
      const sql = `
        SELECT 
          po.*,
          s.name as supplier_name,
          s.contact as supplier_contact
        FROM ${AppConstants.TABLES.PURCHASE_ORDERS} po
        LEFT JOIN ${AppConstants.TABLES.SUPPLIERS} s ON po.supplier_id = s.id
        ORDER BY po.created_at DESC
      `
      
      const resultSet = await this.dbManager.query(sql)
      const orders: PurchaseOrder[] = []

      if (resultSet.goToFirstRow()) {
        do {
          const order = this.mapResultSetToPurchaseOrder(resultSet)
          // 获取订单项
          order.items = await this.getPurchaseOrderItems(order.id!)
          orders.push(order)
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return orders
    } catch (error) {
      console.error('获取采购订单列表失败:', error)
      throw new BusinessError('获取采购订单列表失败', JSON.stringify(error))
    }
  }

  /**
   * 根据ID获取采购订单
   * @param id 采购订单ID
   * @returns 采购订单信息
   */
  async getPurchaseOrderById(id: number): Promise<PurchaseOrder | null> {
    try {
      const sql = `
        SELECT 
          po.*,
          s.name as supplier_name,
          s.contact as supplier_contact
        FROM ${AppConstants.TABLES.PURCHASE_ORDERS} po
        LEFT JOIN ${AppConstants.TABLES.SUPPLIERS} s ON po.supplier_id = s.id
        WHERE po.id = ?
      `
      
      const resultSet = await this.dbManager.query(sql, [id])

      if (resultSet.goToFirstRow()) {
        const order = this.mapResultSetToPurchaseOrder(resultSet)
        order.items = await this.getPurchaseOrderItems(id)
        resultSet.close()
        return order
      }

      resultSet.close()
      return null
    } catch (error) {
      console.error('获取采购订单详情失败:', error)
      throw new BusinessError('获取采购订单详情失败', JSON.stringify(error))
    }
  }

  /**
   * 获取采购订单项
   * @param purchaseOrderId 采购订单ID
   * @returns 采购订单项列表
   */
  async getPurchaseOrderItems(purchaseOrderId: number): Promise<PurchaseOrderItem[]> {
    try {
      const sql = `
        SELECT 
          poi.*,
          p.name as product_name,
          p.description as product_description
        FROM ${AppConstants.TABLES.PURCHASE_ORDER_ITEMS} poi
        LEFT JOIN ${AppConstants.TABLES.PRODUCTS} p ON poi.product_id = p.id
        WHERE poi.purchase_order_id = ?
        ORDER BY poi.created_at
      `
      
      const resultSet = await this.dbManager.query(sql, [purchaseOrderId])
      const items: PurchaseOrderItem[] = []

      if (resultSet.goToFirstRow()) {
        do {
          items.push(this.mapResultSetToPurchaseOrderItem(resultSet))
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return items
    } catch (error) {
      console.error('获取采购订单项失败:', error)
      throw new BusinessError('获取采购订单项失败', JSON.stringify(error))
    }
  }

  /**
   * 创建采购订单
   * @param orderData 采购订单数据
   * @returns 新创建的采购订单ID
   */
  async createPurchaseOrder(orderData: PurchaseOrderFormData): Promise<number> {
    const store = this.dbManager.getStore()
    if (!store) {
      throw new BusinessError('数据库未初始化')
    }

    try {
      // 开始事务
      await store.beginTransaction()

      const now = FormatUtils.getCurrentDateTime()
      
      // 计算总金额
      let totalAmount = 0
      for (const item of orderData.items) {
        totalAmount += item.quantity * item.unitPrice
      }

      // 插入采购订单
      const orderValues: relationalStore.ValuesBucket = {
        supplier_id: orderData.supplierId,
        order_date: orderData.orderDate,
        total_amount: totalAmount,
        status: orderData.status || AppConstants.ORDER_STATUS.PENDING,
        created_at: now,
        updated_at: now
      }

      const orderId = await this.dbManager.insert(AppConstants.TABLES.PURCHASE_ORDERS, orderValues)

      // 插入采购订单项
      for (const item of orderData.items) {
        const itemValues: relationalStore.ValuesBucket = {
          purchase_order_id: orderId,
          product_id: item.productId,
          quantity: item.quantity,
          unit_price: item.unitPrice,
          created_at: now,
          updated_at: now
        }
        await this.dbManager.insert(AppConstants.TABLES.PURCHASE_ORDER_ITEMS, itemValues)
      }

      // 提交事务
      await store.commit()
      return orderId
    } catch (error) {
      // 回滚事务
      await store.rollBack()
      console.error('创建采购订单失败:', error)
      throw new BusinessError('创建采购订单失败', JSON.stringify(error))
    }
  }

  /**
   * 更新采购订单状态
   * @param id 采购订单ID
   * @param status 新状态
   * @returns 受影响的行数
   */
  async updatePurchaseOrderStatus(id: number, status: string): Promise<number> {
    try {
      const values: relationalStore.ValuesBucket = {
        status: status,
        updated_at: FormatUtils.getCurrentDateTime()
      }

      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.PURCHASE_ORDERS)
      predicates.equalTo('id', id)

      const result = await this.dbManager.update(AppConstants.TABLES.PURCHASE_ORDERS, values, predicates)

      // 如果状态更新为已收货，更新产品库存
      if (status === AppConstants.ORDER_STATUS.RECEIVED) {
        await this.updateProductStockForReceivedOrder(id)
      }

      return result
    } catch (error) {
      console.error('更新采购订单状态失败:', error)
      throw new BusinessError('更新采购订单状态失败', JSON.stringify(error))
    }
  }

  /**
   * 删除采购订单
   * @param id 采购订单ID
   * @returns 受影响的行数
   */
  async deletePurchaseOrder(id: number): Promise<number> {
    const store = this.dbManager.getStore()
    if (!store) {
      throw new BusinessError('数据库未初始化')
    }

    try {
      // 开始事务
      await store.beginTransaction()

      // 删除采购订单项
      const itemPredicates = new relationalStore.RdbPredicates(AppConstants.TABLES.PURCHASE_ORDER_ITEMS)
      itemPredicates.equalTo('purchase_order_id', id)
      await this.dbManager.delete(itemPredicates)

      // 删除采购订单
      const orderPredicates = new relationalStore.RdbPredicates(AppConstants.TABLES.PURCHASE_ORDERS)
      orderPredicates.equalTo('id', id)
      const result = await this.dbManager.delete(orderPredicates)

      // 提交事务
      await store.commit()
      return result
    } catch (error) {
      // 回滚事务
      await store.rollBack()
      console.error('删除采购订单失败:', error)
      throw new BusinessError('删除采购订单失败', JSON.stringify(error))
    }
  }

  /**
   * 更新已收货订单的产品库存
   * @param orderId 采购订单ID
   */
  private async updateProductStockForReceivedOrder(orderId: number): Promise<void> {
    try {
      const items = await this.getPurchaseOrderItems(orderId)
      
      for (const item of items) {
        const sql = `
          UPDATE ${AppConstants.TABLES.PRODUCTS} 
          SET stock_quantity = stock_quantity + ?, updated_at = ? 
          WHERE id = ?
        `
        await this.dbManager.execute(sql, [
          item.quantity, 
          FormatUtils.getCurrentDateTime(), 
          item.productId
        ])
      }
    } catch (error) {
      console.error('更新产品库存失败:', error)
      throw new BusinessError('更新产品库存失败', JSON.stringify(error))
    }
  }

  /**
   * 将ResultSet映射为PurchaseOrder对象
   * @param resultSet 查询结果集
   * @returns PurchaseOrder对象
   */
  private mapResultSetToPurchaseOrder(resultSet: relationalStore.ResultSet): PurchaseOrder {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      supplierId: resultSet.getLong(resultSet.getColumnIndex('supplier_id')),
      orderDate: resultSet.getString(resultSet.getColumnIndex('order_date')),
      totalAmount: resultSet.getDouble(resultSet.getColumnIndex('total_amount')),
      status: resultSet.getString(resultSet.getColumnIndex('status')),
      createdAt: resultSet.getString(resultSet.getColumnIndex('created_at')),
      updatedAt: resultSet.getString(resultSet.getColumnIndex('updated_at')),
      supplier: {
        id: resultSet.getLong(resultSet.getColumnIndex('supplier_id')),
        name: resultSet.getString(resultSet.getColumnIndex('supplier_name')),
        contact: resultSet.getString(resultSet.getColumnIndex('supplier_contact')),
        createdAt: '',
        updatedAt: ''
      }
    }
  }

  /**
   * 将ResultSet映射为PurchaseOrderItem对象
   * @param resultSet 查询结果集
   * @returns PurchaseOrderItem对象
   */
  private mapResultSetToPurchaseOrderItem(resultSet: relationalStore.ResultSet): PurchaseOrderItem {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      purchaseOrderId: resultSet.getLong(resultSet.getColumnIndex('purchase_order_id')),
      productId: resultSet.getLong(resultSet.getColumnIndex('product_id')),
      quantity: resultSet.getLong(resultSet.getColumnIndex('quantity')),
      unitPrice: resultSet.getDouble(resultSet.getColumnIndex('unit_price')),
      createdAt: resultSet.getString(resultSet.getColumnIndex('created_at')),
      updatedAt: resultSet.getString(resultSet.getColumnIndex('updated_at')),
      product: {
        id: resultSet.getLong(resultSet.getColumnIndex('product_id')),
        name: resultSet.getString(resultSet.getColumnIndex('product_name')),
        description: resultSet.getString(resultSet.getColumnIndex('product_description')),
        price: 0,
        stockQuantity: 0,
        createdAt: '',
        updatedAt: ''
      }
    }
  }
}