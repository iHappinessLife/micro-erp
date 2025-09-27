import relationalStore from '@ohos.data.relationalStore'
import { DatabaseManager } from '../database/DatabaseManager'
import { SalesOrder, SalesOrderItem, SalesOrderFormData, Customer, Product, SalesStatistics, TopProduct } from '../model/DataModels'
import { AppConstants } from '../common/constants/AppConstants'
import { BusinessError } from '../common/errors/AppError'

/**
 * 销售订单服务
 * 负责销售订单的增删改查操作
 */
export class SalesOrderService {
  private dbManager: DatabaseManager

  constructor() {
    this.dbManager = DatabaseManager.getInstance()
  }

  /**
   * 生成订单号
   */
  private async generateOrderNumber(): Promise<string> {
    const now = new Date()
    const dateStr = now.getFullYear().toString() + 
                   (now.getMonth() + 1).toString().padStart(2, '0') + 
                   now.getDate().toString().padStart(2, '0')
    
    // 获取当天的订单数量
    const countSql = `
      SELECT COUNT(*) as count 
      FROM ${AppConstants.TABLES.SALES_ORDERS} 
      WHERE order_number LIKE ?
    `
    
    try {
      const resultSet = await this.dbManager.query(countSql, [`SO${dateStr}%`])
      let count = 0
      if (resultSet.goToFirstRow()) {
        count = resultSet.getLong(resultSet.getColumnIndex('count'))
      }
      resultSet.close()
      
      const sequence = (count + 1).toString().padStart(3, '0')
      return `SO${dateStr}${sequence}`
    } catch (error) {
      console.error('生成订单号失败:', error)
      throw new BusinessError('生成订单号失败', JSON.stringify(error))
    }
  }

  /**
   * 更新销售订单状态
   */
  async updateSalesOrderStatus(orderId: number, status: string): Promise<void> {
    const sql = `
      UPDATE ${AppConstants.TABLES.SALES_ORDERS} 
      SET status = ?, updated_at = datetime('now') 
      WHERE id = ?
    `
    
    try {
      await this.dbManager.execute(sql, [status, orderId])
    } catch (error) {
      console.error('更新销售订单状态失败:', error)
      throw new BusinessError('更新销售订单状态失败', JSON.stringify(error))
    }
  }

  /**
   * 获取所有销售订单
   * @returns Promise<SalesOrder[]> 销售订单列表
   */
  async getSalesOrders(): Promise<SalesOrder[]> {
    try {
      const sql = `
        SELECT so.*, c.name as customer_name 
        FROM ${AppConstants.TABLES.SALES_ORDERS} so
        LEFT JOIN ${AppConstants.TABLES.CUSTOMERS} c ON so.customer_id = c.id
        ORDER BY so.created_at DESC
      `
      
      const resultSet = await this.dbManager.query(sql)
      const orders: SalesOrder[] = []

      if (resultSet.goToFirstRow()) {
        do {
          const order = this.mapResultSetToSalesOrder(resultSet)
          // 获取订单项
          order.items = await this.getSalesOrderItems(order.id!)
          orders.push(order)
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return orders
    } catch (error) {
      console.error('获取销售订单列表失败:', error)
      throw new BusinessError('获取销售订单列表失败', JSON.stringify(error))
    }
  }

  /**
   * 根据ID获取销售订单
   * @param id 销售订单ID
   * @returns Promise<SalesOrder | null> 销售订单信息
   */
  async getSalesOrderById(id: number): Promise<SalesOrder | null> {
    try {
      const sql = `
        SELECT so.*, c.name as customer_name 
        FROM ${AppConstants.TABLES.SALES_ORDERS} so
        LEFT JOIN ${AppConstants.TABLES.CUSTOMERS} c ON so.customer_id = c.id
        WHERE so.id = ?
      `
      const resultSet = await this.dbManager.query(sql, [id])

      if (resultSet.goToFirstRow()) {
        const order = this.mapResultSetToSalesOrder(resultSet)
        order.items = await this.getSalesOrderItems(order.id!)
        resultSet.close()
        return order
      }

      resultSet.close()
      return null
    } catch (error) {
      console.error('获取销售订单详情失败:', error)
      throw new BusinessError('获取销售订单详情失败', JSON.stringify(error))
    }
  }

  /**
   * 创建销售订单
   * @param orderData 销售订单数据
   * @returns Promise<number> 新创建的销售订单ID
   */
  async createSalesOrder(orderData: SalesOrderFormData): Promise<number> {
    try {
      // 生成订单号
      const orderNumber = await this.generateOrderNumber()
      
      // 计算总金额
      const totalAmount = orderData.items.reduce((sum, item) => sum + (item.quantity * item.unitPrice), 0)
      
      // 插入销售订单
      const orderId = await this.dbManager.insert(AppConstants.TABLES.SALES_ORDERS, {
        order_number: orderNumber,
        customer_id: orderData.customerId,
        order_date: orderData.orderDate,
        total_amount: totalAmount,
        status: orderData.status || AppConstants.ORDER_STATUS.PENDING,
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString()
      })

      // 插入订单项
      for (const item of orderData.items) {
        await this.dbManager.insert(AppConstants.TABLES.SALES_ORDER_ITEMS, {
          sales_order_id: orderId,
          product_id: item.productId,
          quantity: item.quantity,
          unit_price: item.unitPrice,
          created_at: new Date().toISOString(),
          updated_at: new Date().toISOString()
        })
      }

      return orderId
    } catch (error) {
      console.error('创建销售订单失败:', error)
      throw new BusinessError('创建销售订单失败', JSON.stringify(error))
    }
  }

  /**
   * 更新销售订单
   * @param id 销售订单ID
   * @param orderData 更新的销售订单数据
   * @returns Promise<boolean> 更新是否成功
   */
  async updateSalesOrder(id: number, orderData: Partial<SalesOrderFormData>): Promise<boolean> {
    try {
      const updateData: relationalStore.ValuesBucket = {
        updated_at: new Date().toISOString()
      }
      
      if (orderData.customerId !== undefined) updateData.customer_id = orderData.customerId
      if (orderData.orderDate !== undefined) updateData.order_date = orderData.orderDate
      if (orderData.status !== undefined) updateData.status = orderData.status

      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.SALES_ORDERS)
      predicates.equalTo('id', id)
      
      const result = await this.dbManager.update(AppConstants.TABLES.SALES_ORDERS, updateData, predicates)
      return result > 0
    } catch (error) {
      console.error('更新销售订单失败:', error)
      throw new BusinessError('更新销售订单失败', JSON.stringify(error))
    }
  }

  /**
   * 删除销售订单
   * @param id 销售订单ID
   * @returns Promise<boolean> 删除是否成功
   */
  async deleteSalesOrder(id: number): Promise<boolean> {
    try {
      // 先删除订单项
      const itemPredicates = new relationalStore.RdbPredicates(AppConstants.TABLES.SALES_ORDER_ITEMS)
      itemPredicates.equalTo('sales_order_id', id)
      await this.dbManager.delete(itemPredicates)
      
      // 再删除订单
      const orderPredicates = new relationalStore.RdbPredicates(AppConstants.TABLES.SALES_ORDERS)
      orderPredicates.equalTo('id', id)
      const result = await this.dbManager.delete(orderPredicates)
      return result > 0
    } catch (error) {
      console.error('删除销售订单失败:', error)
      throw new BusinessError('删除销售订单失败', JSON.stringify(error))
    }
  }

  /**
   * 获取销售统计数据
   * @param startDate 开始日期
   * @param endDate 结束日期
   * @returns Promise<SalesStatistics> 销售统计数据
   */
  async getSalesStatistics(startDate: string, endDate: string): Promise<SalesStatistics> {
    try {
      // 获取销售总额和订单数量
      const totalSql = `
        SELECT 
          COUNT(*) as total_orders,
          COALESCE(SUM(total_amount), 0) as total_amount
        FROM ${AppConstants.TABLES.SALES_ORDERS} 
        WHERE order_date BETWEEN ? AND ?
      `
      const totalResult = await this.dbManager.query(totalSql, [startDate, endDate])
      
      let totalOrders = 0
      let totalAmount = 0
      
      if (totalResult.goToFirstRow()) {
        totalOrders = totalResult.getLong(totalResult.getColumnIndex('total_orders'))
        totalAmount = totalResult.getDouble(totalResult.getColumnIndex('total_amount'))
      }
      totalResult.close()

      // 获取按状态分组的统计
      const statusSql = `
        SELECT status, COUNT(*) as count
        FROM ${AppConstants.TABLES.SALES_ORDERS} 
        WHERE order_date BETWEEN ? AND ?
        GROUP BY status
      `
      const statusResult = await this.dbManager.query(statusSql, [startDate, endDate])
      
      const statusStats: Record<string, number> = {}
      while (statusResult.goToNextRow()) {
        const status = statusResult.getString(statusResult.getColumnIndex('status'))
        const count = statusResult.getLong(statusResult.getColumnIndex('count'))
        statusStats[status] = count
      }
      statusResult.close()

      return {
        totalSales: totalAmount,
        totalOrders: totalOrders,
        averageOrderValue: totalOrders > 0 ? totalAmount / totalOrders : 0
      }
    } catch (error) {
      console.error('获取销售统计失败:', error)
      throw new BusinessError('获取销售统计失败', JSON.stringify(error))
    }
  }

  /**
   * 获取热销产品
   * @param limit 返回数量限制
   * @returns Promise<TopProduct[]> 热销产品列表
   */
  async getTopProducts(limit: number = 10): Promise<TopProduct[]> {
    try {
      const sql = `
        SELECT 
          p.id,
          p.name,
          p.sku,
          SUM(soi.quantity) as total_sold,
          SUM(soi.quantity * soi.unit_price) as total_revenue
        FROM ${AppConstants.TABLES.SALES_ORDER_ITEMS} soi
        JOIN ${AppConstants.TABLES.PRODUCTS} p ON soi.product_id = p.id
        JOIN ${AppConstants.TABLES.SALES_ORDERS} so ON soi.sales_order_id = so.id
        WHERE so.status != 'cancelled'
        GROUP BY p.id, p.name, p.sku
        ORDER BY total_sold DESC
        LIMIT ?
      `
      
      const resultSet = await this.dbManager.query(sql, [limit])
      const products: TopProduct[] = []

      while (resultSet.goToNextRow()) {
        products.push({
          productId: resultSet.getLong(resultSet.getColumnIndex('id')),
          productName: resultSet.getString(resultSet.getColumnIndex('name')),
          totalQuantity: resultSet.getLong(resultSet.getColumnIndex('total_sold')),
          totalRevenue: resultSet.getDouble(resultSet.getColumnIndex('total_revenue'))
        })
      }

      resultSet.close()
      return products
    } catch (error) {
      console.error('获取热销产品失败:', error)
      throw new BusinessError('获取热销产品失败', JSON.stringify(error))
    }
  }

  /**
   * 将数据库结果集映射到SalesOrder对象
   * @param resultSet 数据库结果集
   * @returns SalesOrder 销售订单对象
   */
  private mapResultSetToSalesOrder(resultSet: relationalStore.ResultSet): SalesOrder {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      customerId: resultSet.getLong(resultSet.getColumnIndex('customer_id')),
      orderDate: resultSet.getString(resultSet.getColumnIndex('order_date')),
      totalAmount: resultSet.getDouble(resultSet.getColumnIndex('total_amount')),
      status: resultSet.getString(resultSet.getColumnIndex('status')),
      createdAt: resultSet.getString(resultSet.getColumnIndex('created_at')),
      updatedAt: resultSet.getString(resultSet.getColumnIndex('updated_at'))
    }
  }

  /**
   * 获取销售订单项
   * @param orderId 销售订单ID
   * @returns Promise<SalesOrderItem[]> 销售订单项列表
   */
  async getSalesOrderItems(orderId: number): Promise<SalesOrderItem[]> {
    try {
      const sql = `
        SELECT soi.*, p.name as product_name, p.sku
        FROM ${AppConstants.TABLES.SALES_ORDER_ITEMS} soi
        LEFT JOIN ${AppConstants.TABLES.PRODUCTS} p ON soi.product_id = p.id
        WHERE soi.sales_order_id = ?
      `
      const resultSet = await this.dbManager.query(sql, [orderId])
      const items: SalesOrderItem[] = []
  
      if (resultSet.goToFirstRow()) {
        do {
          const item = this.mapResultSetToSalesOrderItem(resultSet)
          items.push(item)
        } while (resultSet.goToNextRow())
      }
  
      resultSet.close()
      return items
    } catch (error) {
      console.error('获取销售订单项失败:', error)
      throw new BusinessError('获取销售订单项失败', JSON.stringify(error))
    }
  }

  /**
   * 将数据库结果集映射到SalesOrderItem对象
   * @param resultSet 数据库结果集
   * @returns SalesOrderItem 销售订单项对象
   */
  private mapResultSetToSalesOrderItem(resultSet: relationalStore.ResultSet): SalesOrderItem {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      salesOrderId: resultSet.getLong(resultSet.getColumnIndex('sales_order_id')),
      productId: resultSet.getLong(resultSet.getColumnIndex('product_id')),
      quantity: resultSet.getLong(resultSet.getColumnIndex('quantity')),
      unitPrice: resultSet.getDouble(resultSet.getColumnIndex('unit_price')),
      createdAt: resultSet.getString(resultSet.getColumnIndex('created_at')),
      updatedAt: resultSet.getString(resultSet.getColumnIndex('updated_at'))
    }
  }
}