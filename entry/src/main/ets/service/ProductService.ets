import relationalStore from '@ohos.data.relationalStore'
import { DatabaseManager } from '../database/DatabaseManager'
import { Product, ProductFormData, InventorySummary } from '../model/DataModels'
import { AppConstants } from '../common/constants/AppConstants'
import { FormatUtils } from '../common/utils/FormatUtils'
import { BusinessError } from '../common/errors/AppError'

/**
 * 产品服务类
 * 负责产品相关的数据库操作
 */
export class ProductService {
  private dbManager: DatabaseManager

  constructor() {
    this.dbManager = DatabaseManager.getInstance()
  }

  /**
   * 获取所有产品列表
   * @param searchTerm 搜索关键词（可选）
   * @returns 产品列表
   */
  async getProducts(searchTerm?: string): Promise<Product[]> {
    try {
      let sql = `SELECT * FROM ${AppConstants.TABLES.PRODUCTS}`
      let bindArgs: Array<relationalStore.ValueType> = []

      if (searchTerm && searchTerm.trim()) {
        sql += ' WHERE name LIKE ? OR description LIKE ?'
        const searchPattern = `%${searchTerm.trim()}%`
        bindArgs = [searchPattern, searchPattern]
      }

      sql += ' ORDER BY created_at DESC'

      const resultSet = await this.dbManager.query(sql, bindArgs)
      const products: Product[] = []

      if (resultSet.goToFirstRow()) {
        do {
          products.push(this.mapResultSetToProduct(resultSet))
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return products
    } catch (error) {
      console.error('获取产品列表失败:', error)
      throw new BusinessError('获取产品列表失败', JSON.stringify(error))
    }
  }

  /**
   * 根据ID获取产品
   * @param id 产品ID
   * @returns 产品信息
   */
  async getProductById(id: number): Promise<Product | null> {
    try {
      const sql = `SELECT * FROM ${AppConstants.TABLES.PRODUCTS} WHERE id = ?`
      const resultSet = await this.dbManager.query(sql, [id])

      if (resultSet.goToFirstRow()) {
        const product = this.mapResultSetToProduct(resultSet)
        resultSet.close()
        return product
      }

      resultSet.close()
      return null
    } catch (error) {
      console.error('获取产品详情失败:', error)
      throw new BusinessError('获取产品详情失败', JSON.stringify(error))
    }
  }

  /**
   * 创建新产品
   * @param productData 产品数据
   * @returns 新创建的产品ID
   */
  async createProduct(productData: ProductFormData): Promise<number> {
    try {
      const now = FormatUtils.getCurrentDateTime()
      const values: relationalStore.ValuesBucket = {
        name: productData.name,
        description: productData.description || '',
        price: productData.price,
        stock_quantity: productData.stockQuantity || 0,
        created_at: now,
        updated_at: now
      }

      return await this.dbManager.insert(AppConstants.TABLES.PRODUCTS, values)
    } catch (error) {
      console.error('创建产品失败:', error)
      throw new BusinessError('创建产品失败', JSON.stringify(error))
    }
  }

  /**
   * 更新产品信息
   * @param id 产品ID
   * @param productData 更新的产品数据
   * @returns 受影响的行数
   */
  async updateProduct(id: number, productData: ProductFormData): Promise<number> {
    try {
      const values: relationalStore.ValuesBucket = {
        name: productData.name,
        description: productData.description || '',
        price: productData.price,
        stock_quantity: productData.stockQuantity || 0,
        updated_at: FormatUtils.getCurrentDateTime()
      }

      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.PRODUCTS)
      predicates.equalTo('id', id)

      return await this.dbManager.update(AppConstants.TABLES.PRODUCTS, values, predicates)
    } catch (error) {
      console.error('更新产品失败:', error)
      throw new BusinessError('更新产品失败', JSON.stringify(error))
    }
  }

  /**
   * 删除产品
   * @param id 产品ID
   * @returns 受影响的行数
   */
  async deleteProduct(id: number): Promise<number> {
    try {
      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.PRODUCTS)
      predicates.equalTo('id', id)

      return await this.dbManager.delete(predicates)
    } catch (error) {
      console.error('删除产品失败:', error)
      throw new BusinessError('删除产品失败', JSON.stringify(error))
    }
  }

  /**
   * 更新产品库存
   * @param id 产品ID
   * @param quantity 库存变化量（正数增加，负数减少）
   * @returns 受影响的行数
   */
  async updateProductStock(id: number, quantity: number): Promise<number> {
    try {
      const sql = `
        UPDATE ${AppConstants.TABLES.PRODUCTS} 
        SET stock_quantity = stock_quantity + ?, updated_at = ? 
        WHERE id = ?
      `
      await this.dbManager.execute(sql, [quantity, FormatUtils.getCurrentDateTime(), id])
      return 1
    } catch (error) {
      console.error('更新产品库存失败:', error)
      throw new BusinessError('更新产品库存失败', JSON.stringify(error))
    }
  }

  /**
   * 获取库存汇总信息
   * @returns 库存汇总数据
   */
  async getInventorySummary(): Promise<InventorySummary> {
    try {
      const sql = `
        SELECT 
          COUNT(*) as total_products,
          SUM(price * stock_quantity) as total_value,
          SUM(CASE WHEN stock_quantity <= 10 AND stock_quantity > 0 THEN 1 ELSE 0 END) as low_stock,
          SUM(CASE WHEN stock_quantity = 0 THEN 1 ELSE 0 END) as out_of_stock
        FROM ${AppConstants.TABLES.PRODUCTS}
      `

      const resultSet = await this.dbManager.query(sql)
      let summary: InventorySummary = {
        totalProducts: 0,
        totalValue: 0,
        lowStockProducts: 0,
        outOfStockProducts: 0
      }

      if (resultSet.goToFirstRow()) {
        summary = {
          totalProducts: resultSet.getLong(resultSet.getColumnIndex('total_products')),
          totalValue: resultSet.getDouble(resultSet.getColumnIndex('total_value')),
          lowStockProducts: resultSet.getLong(resultSet.getColumnIndex('low_stock')),
          outOfStockProducts: resultSet.getLong(resultSet.getColumnIndex('out_of_stock'))
        }
      }

      resultSet.close()
      return summary
    } catch (error) {
      console.error('获取库存汇总失败:', error)
      throw new BusinessError('获取库存汇总失败', JSON.stringify(error))
    }
  }

  /**
   * 将ResultSet映射为Product对象
   * @param resultSet 查询结果集
   * @returns Product对象
   */
  private mapResultSetToProduct(resultSet: relationalStore.ResultSet): Product {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      name: resultSet.getString(resultSet.getColumnIndex('name')),
      description: resultSet.getString(resultSet.getColumnIndex('description')),
      price: resultSet.getDouble(resultSet.getColumnIndex('price')),
      stockQuantity: resultSet.getLong(resultSet.getColumnIndex('stock_quantity')),
      createdAt: resultSet.getString(resultSet.getColumnIndex('created_at')),
      updatedAt: resultSet.getString(resultSet.getColumnIndex('updated_at'))
    }
  }
}