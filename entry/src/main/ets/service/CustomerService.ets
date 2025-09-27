import relationalStore from '@ohos.data.relationalStore'
import { DatabaseManager } from '../database/DatabaseManager'
import { Customer, CustomerFormData } from '../model/DataModels'
import { AppConstants } from '../common/constants/AppConstants'
import { FormatUtils } from '../common/utils/FormatUtils'
import { BusinessError } from '../common/errors/AppError'

/**
 * 客户服务类
 * 负责客户相关的数据库操作
 */
export class CustomerService {
  private dbManager: DatabaseManager

  constructor() {
    this.dbManager = DatabaseManager.getInstance()
  }

  /**
   * 获取所有客户列表
   * @returns 客户列表
   */
  async getCustomers(): Promise<Customer[]> {
    try {
      const sql = `SELECT * FROM ${AppConstants.TABLES.CUSTOMERS} ORDER BY created_at DESC`
      const resultSet = await this.dbManager.query(sql)
      const customers: Customer[] = []

      if (resultSet.goToFirstRow()) {
        do {
          customers.push(this.mapResultSetToCustomer(resultSet))
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return customers
    } catch (error) {
      console.error('获取客户列表失败:', error)
      throw new BusinessError('获取客户列表失败', JSON.stringify(error))
    }
  }

  async getCustomerById(id: number): Promise<Customer | null> {
    try {
      const sql = `SELECT * FROM ${AppConstants.TABLES.CUSTOMERS} WHERE id = ?`
      const resultSet = await this.dbManager.query(sql, [id])

      if (resultSet.goToFirstRow()) {
        const customer = this.mapResultSetToCustomer(resultSet)
        resultSet.close()
        return customer
      }

      resultSet.close()
      return null
    } catch (error) {
      console.error('获取客户详情失败:', error)
      throw new BusinessError('获取客户详情失败', JSON.stringify(error))
    }
  }

  async createCustomer(customerData: CustomerFormData): Promise<number> {
    try {
      const now = FormatUtils.getCurrentDateTime()
      const values: relationalStore.ValuesBucket = {
        name: customerData.name,
        contact: customerData.contact || '',
        created_at: now,
        updated_at: now
      }

      return await this.dbManager.insert(AppConstants.TABLES.CUSTOMERS, values)
    } catch (error) {
      console.error('创建客户失败:', error)
      throw new BusinessError('创建客户失败', JSON.stringify(error))
    }
  }

  async updateCustomer(id: number, customerData: CustomerFormData): Promise<number> {
    try {
      const values: relationalStore.ValuesBucket = {
        name: customerData.name,
        contact: customerData.contact || '',
        updated_at: FormatUtils.getCurrentDateTime()
      }

      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.CUSTOMERS)
      predicates.equalTo('id', id)

      return await this.dbManager.update(AppConstants.TABLES.CUSTOMERS, values, predicates)
    } catch (error) {
      console.error('更新客户失败:', error)
      throw new BusinessError('更新客户失败', JSON.stringify(error))
    }
  }

  async deleteCustomer(id: number): Promise<number> {
    try {
      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.CUSTOMERS)
      predicates.equalTo('id', id)

      return await this.dbManager.delete(predicates)
    } catch (error) {
      console.error('删除客户失败:', error)
      throw new BusinessError('删除客户失败', JSON.stringify(error))
    }
  }

  /**
   * 将ResultSet映射为Customer对象
   * @param resultSet 查询结果集
   * @returns Customer对象
   */
  private mapResultSetToCustomer(resultSet: relationalStore.ResultSet): Customer {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      name: resultSet.getString(resultSet.getColumnIndex('name')),
      contact: resultSet.getString(resultSet.getColumnIndex('contact')),
      createdAt: resultSet.getString(resultSet.getColumnIndex('created_at')),
      updatedAt: resultSet.getString(resultSet.getColumnIndex('updated_at'))
    }
  }
}