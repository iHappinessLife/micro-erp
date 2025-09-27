import relationalStore from '@ohos.data.relationalStore'
import { DatabaseManager } from '../database/DatabaseManager'
import { Supplier, SupplierFormData } from '../model/DataModels'
import { AppConstants } from '../common/constants/AppConstants'
import { FormatUtils } from '../common/utils/FormatUtils'
import { BusinessError } from '../common/errors/AppError'

/**
 * 供应商服务类
 * 负责供应商相关的数据库操作
 */
export class SupplierService {
  private dbManager: DatabaseManager

  constructor() {
    this.dbManager = DatabaseManager.getInstance()
  }

  /**
   * 获取所有供应商列表
   * @returns 供应商列表
   */
  async getSuppliers(): Promise<Supplier[]> {
    try {
      const sql = `SELECT * FROM ${AppConstants.TABLES.SUPPLIERS} ORDER BY created_at DESC`
      const resultSet = await this.dbManager.query(sql)
      const suppliers: Supplier[] = []

      if (resultSet.goToFirstRow()) {
        do {
          suppliers.push(this.mapResultSetToSupplier(resultSet))
        } while (resultSet.goToNextRow())
      }

      resultSet.close()
      return suppliers
    } catch (error) {
      console.error('获取供应商列表失败:', error)
      throw new BusinessError('获取供应商列表失败', JSON.stringify(error))
    }
  }

  async getSupplierById(id: number): Promise<Supplier | null> {
    try {
      const sql = `SELECT * FROM ${AppConstants.TABLES.SUPPLIERS} WHERE id = ?`
      const resultSet = await this.dbManager.query(sql, [id])

      if (resultSet.goToFirstRow()) {
        const supplier = this.mapResultSetToSupplier(resultSet)
        resultSet.close()
        return supplier
      }

      resultSet.close()
      return null
    } catch (error) {
      console.error('获取供应商详情失败:', error)
      throw new BusinessError('获取供应商详情失败', JSON.stringify(error))
    }
  }

  async createSupplier(supplierData: SupplierFormData): Promise<number> {
    try {
      const now = FormatUtils.getCurrentDateTime()
      const values: relationalStore.ValuesBucket = {
        name: supplierData.name,
        contact: supplierData.contact || '',
        created_at: now,
        updated_at: now
      }

      return await this.dbManager.insert(AppConstants.TABLES.SUPPLIERS, values)
    } catch (error) {
      console.error('创建供应商失败:', error)
      throw new BusinessError('创建供应商失败', JSON.stringify(error))
    }
  }

  async updateSupplier(id: number, supplierData: SupplierFormData): Promise<number> {
    try {
      const values: relationalStore.ValuesBucket = {
        name: supplierData.name,
        contact: supplierData.contact || '',
        updated_at: FormatUtils.getCurrentDateTime()
      }

      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.SUPPLIERS)
      predicates.equalTo('id', id)

      return await this.dbManager.update(AppConstants.TABLES.SUPPLIERS, values, predicates)
    } catch (error) {
      console.error('更新供应商失败:', error)
      throw new BusinessError('更新供应商失败', JSON.stringify(error))
    }
  }

  async deleteSupplier(id: number): Promise<number> {
    try {
      const predicates = new relationalStore.RdbPredicates(AppConstants.TABLES.SUPPLIERS)
      predicates.equalTo('id', id)

      return await this.dbManager.delete(predicates)
    } catch (error) {
      console.error('删除供应商失败:', error)
      throw new BusinessError('删除供应商失败', JSON.stringify(error))
    }
  }

  /**
   * 将ResultSet映射为Supplier对象
   * @param resultSet 查询结果集
   * @returns Supplier对象
   */
  private mapResultSetToSupplier(resultSet: relationalStore.ResultSet): Supplier {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      name: resultSet.getString(resultSet.getColumnIndex('name')),
      contact: resultSet.getString(resultSet.getColumnIndex('contact')),
      createdAt: resultSet.getString(resultSet.getColumnIndex('created_at')),
      updatedAt: resultSet.getString(resultSet.getColumnIndex('updated_at'))
    }
  }
}