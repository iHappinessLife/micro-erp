import relationalStore from '@ohos.data.relationalStore'
import { DatabaseManager } from '../database/DatabaseManager'
import { InventorySummary, SalesSummary, ProfitLoss, TopSellingProduct, TopCustomer, LowStockProduct } from '../model/DataModels'
import { AppConstants } from '../common/constants/AppConstants'
import { BusinessError } from '../common/errors/AppError'

/**
 * 报表服务类
 * 负责各种报表统计数据的查询和计算
 */
export class ReportService {
  private dbManager: DatabaseManager

  constructor() {
    this.dbManager = DatabaseManager.getInstance()
  }

  /**
   * 获取库存汇总报表
   * @returns 库存汇总数据
   */
  async getInventorySummary(): Promise<InventorySummary> {
    try {
      const sql = `
        SELECT 
          COUNT(*) as total_products,
          SUM(price * stock_quantity) as total_value,
          SUM(CASE WHEN stock_quantity <= 10 AND stock_quantity > 0 THEN 1 ELSE 0 END) as low_stock_products,
          SUM(CASE WHEN stock_quantity = 0 THEN 1 ELSE 0 END) as out_of_stock_products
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
          lowStockProducts: resultSet.getLong(resultSet.getColumnIndex('low_stock_products')),
          outOfStockProducts: resultSet.getLong(resultSet.getColumnIndex('out_of_stock_products'))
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
   * 获取销售汇总报表
   * @param startDate 开始日期
   * @param endDate 结束日期
   * @param groupBy 分组方式 ('daily' | 'monthly' | 'yearly')
   * @returns 销售汇总数据列表
   */
  async getSalesSummary(startDate: string, endDate: string, groupBy: 'daily' | 'monthly' | 'yearly' = 'monthly'): Promise<SalesSummary[]> {
    try {
      let dateFormat = '%Y-%m'
      if (groupBy === 'daily') {
        dateFormat = '%Y-%m-%d'
      } else if (groupBy === 'yearly') {
        dateFormat = '%Y'
      }

      const sql = `
        SELECT 
          strftime('${dateFormat}', order_date) as period,
          COUNT(*) as total_orders,
          SUM(total_amount) as total_sales,
          AVG(total_amount) as average_order_value
        FROM ${AppConstants.TABLES.SALES_ORDERS}
        WHERE order_date BETWEEN ? AND ?
        AND status != '${AppConstants.ORDER_STATUS.CANCELLED}'
        GROUP BY strftime('${dateFormat}', order_date)
        ORDER BY period DESC
      `

      const resultSet = await this.dbManager.query(sql, [startDate, endDate])
      const summaries: SalesSummary[] = []

      if (resultSet.goToFirstRow()) {
        do {
          summaries.push({
            period: resultSet.getString(resultSet.getColumnIndex('period')),
            totalOrders: resultSet.getLong(resultSet.getColumnIndex('total_orders')),
            totalSales: resultSet.getDouble(resultSet.getColumnIndex('total_sales')),
            averageOrderValue: resultSet.getDouble(resultSet.getColumnIndex('average_order_value'))
          })
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return summaries
    } catch (error) {
      console.error('获取销售汇总失败:', error)
      throw new BusinessError('获取销售汇总失败', JSON.stringify(error))
    }
  }

  /**
   * 获取损益报表
   * @param startDate 开始日期
   * @param endDate 结束日期
   * @param groupBy 分组方式 ('monthly' | 'yearly')
   * @returns 损益数据列表
   */
  async getProfitLoss(startDate: string, endDate: string, groupBy: 'monthly' | 'yearly' = 'monthly'): Promise<ProfitLoss[]> {
    try {
      const dateFormat = groupBy === 'yearly' ? '%Y' : '%Y-%m'

      // 获取销售收入
      const revenueSql = `
        SELECT 
          strftime('${dateFormat}', order_date) as period,
          SUM(total_amount) as revenue
        FROM ${AppConstants.TABLES.SALES_ORDERS}
        WHERE order_date BETWEEN ? AND ?
        AND status != '${AppConstants.ORDER_STATUS.CANCELLED}'
        GROUP BY strftime('${dateFormat}', order_date)
      `

      // 获取采购成本
      const costSql = `
        SELECT 
          strftime('${dateFormat}', order_date) as period,
          SUM(total_amount) as cost
        FROM ${AppConstants.TABLES.PURCHASE_ORDERS}
        WHERE order_date BETWEEN ? AND ?
        AND status = '${AppConstants.ORDER_STATUS.RECEIVED}'
        GROUP BY strftime('${dateFormat}', order_date)
      `

      const revenueResult = await this.dbManager.query(revenueSql, [startDate, endDate])
      const costResult = await this.dbManager.query(costSql, [startDate, endDate])

      // 构建收入映射
      const revenueMap = new Map<string, number>()
      if (revenueResult.goToFirstRow()) {
        do {
          const period = revenueResult.getString(revenueResult.getColumnIndex('period'))
          const revenue = revenueResult.getDouble(revenueResult.getColumnIndex('revenue'))
          revenueMap.set(period, revenue)
        } while (revenueResult.goToNextRow())
      }

      // 构建成本映射
      const costMap = new Map<string, number>()
      if (costResult.goToFirstRow()) {
        do {
          const period = costResult.getString(costResult.getColumnIndex('period'))
          const cost = costResult.getDouble(costResult.getColumnIndex('cost'))
          costMap.set(period, cost)
        } while (costResult.goToNextRow())
      }

      // 合并数据并计算利润
      const allPeriods: string[] = []
      for (const period of revenueMap.keys()) {
        if (!allPeriods.includes(period)) {
          allPeriods.push(period)
        }
      }
      for (const period of costMap.keys()) {
        if (!allPeriods.includes(period)) {
          allPeriods.push(period)
        }
      }

      const profitLoss: ProfitLoss[] = []

      for (let i = 0; i < allPeriods.length; i++) {
        const period = allPeriods[i]
        const revenue = revenueMap.get(period) || 0
        const cost = costMap.get(period) || 0
        const profit = revenue - cost
        const margin = revenue > 0 ? (profit / revenue) * 100 : 0

        profitLoss.push({
          period,
          revenue,
          cost,
          profit,
          margin
        })
      }

      // 按期间排序
      profitLoss.sort((a, b) => a.period.localeCompare(b.period))

      revenueResult.close()
      costResult.close()
      return profitLoss
    } catch (error) {
      console.error('获取损益报表失败:', error)
      throw new BusinessError('获取损益报表失败', JSON.stringify(error))
    }
  }

  /**
   * 获取热销产品报表
   * @param startDate 开始日期
   * @param endDate 结束日期
   * @param limit 返回数量限制
   * @returns 热销产品列表
   */
  async getTopSellingProducts(startDate: string, endDate: string, limit: number = 10): Promise<TopSellingProduct[]> {
    try {
      const sql = `
        SELECT 
          p.id as product_id,
          p.name as product_name,
          SUM(soi.quantity) as total_quantity,
          SUM(soi.quantity * soi.unit_price) as total_revenue
        FROM ${AppConstants.TABLES.SALES_ORDER_ITEMS} soi
        JOIN ${AppConstants.TABLES.PRODUCTS} p ON soi.product_id = p.id
        JOIN ${AppConstants.TABLES.SALES_ORDERS} so ON soi.sales_order_id = so.id
        WHERE so.order_date BETWEEN ? AND ?
        AND so.status != '${AppConstants.ORDER_STATUS.CANCELLED}'
        GROUP BY p.id, p.name
        ORDER BY total_quantity DESC
        LIMIT ?
      `

      const resultSet = await this.dbManager.query(sql, [startDate, endDate, limit])
      const products: TopSellingProduct[] = []

      if (resultSet.goToFirstRow()) {
        do {
          products.push({
            productId: resultSet.getLong(resultSet.getColumnIndex('product_id')),
            productName: resultSet.getString(resultSet.getColumnIndex('product_name')),
            totalQuantity: resultSet.getLong(resultSet.getColumnIndex('total_quantity')),
            totalRevenue: resultSet.getDouble(resultSet.getColumnIndex('total_revenue'))
          })
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return products
    } catch (error) {
      console.error('获取热销产品失败:', error)
      throw new BusinessError('获取热销产品失败', JSON.stringify(error))
    }
  }

  /**
   * 获取客户销售排行
   * @param startDate 开始日期
   * @param endDate 结束日期
   * @param limit 返回数量限制
   * @returns 客户销售排行列表
   */
  async getTopCustomers(startDate: string, endDate: string, limit: number = 10): Promise<TopCustomer[]> {
    try {
      const sql = `
        SELECT 
          c.id as customer_id,
          c.name as customer_name,
          COUNT(so.id) as total_orders,
          SUM(so.total_amount) as total_revenue
        FROM ${AppConstants.TABLES.CUSTOMERS} c
        JOIN ${AppConstants.TABLES.SALES_ORDERS} so ON c.id = so.customer_id
        WHERE so.order_date BETWEEN ? AND ?
        AND so.status != '${AppConstants.ORDER_STATUS.CANCELLED}'
        GROUP BY c.id, c.name
        ORDER BY total_revenue DESC
        LIMIT ?
      `

      const resultSet = await this.dbManager.query(sql, [startDate, endDate, limit])
      const customers: TopCustomer[] = []

      if (resultSet.goToFirstRow()) {
        do {
          customers.push({
            customerId: resultSet.getLong(resultSet.getColumnIndex('customer_id')),
            customerName: resultSet.getString(resultSet.getColumnIndex('customer_name')),
            totalOrders: resultSet.getLong(resultSet.getColumnIndex('total_orders')),
            totalRevenue: resultSet.getDouble(resultSet.getColumnIndex('total_revenue'))
          })
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return customers
    } catch (error) {
      console.error('获取客户排行失败:', error)
      throw new BusinessError('获取客户排行失败', JSON.stringify(error))
    }
  }

  /**
   * 获取库存预警产品
   * @param threshold 库存预警阈值
   * @returns 库存预警产品列表
   */
  async getLowStockProducts(threshold: number = 10): Promise<LowStockProduct[]> {
    try {
      const sql = `
        SELECT 
          id as product_id,
          name as product_name,
          stock_quantity as current_stock,
          (stock_quantity * price) as stock_value
        FROM ${AppConstants.TABLES.PRODUCTS}
        WHERE stock_quantity <= ?
        ORDER BY stock_quantity ASC
      `

      const resultSet = await this.dbManager.query(sql, [threshold])
      const products: LowStockProduct[] = []

      if (resultSet.goToFirstRow()) {
        do {
          products.push({
            productId: resultSet.getLong(resultSet.getColumnIndex('product_id')),
            productName: resultSet.getString(resultSet.getColumnIndex('product_name')),
            currentStock: resultSet.getLong(resultSet.getColumnIndex('current_stock')),
            stockValue: resultSet.getDouble(resultSet.getColumnIndex('stock_value'))
          })
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return products
    } catch (error) {
      console.error('获取库存预警产品失败:', error)
      throw new BusinessError('获取库存预警产品失败', JSON.stringify(error))
    }
  }
}