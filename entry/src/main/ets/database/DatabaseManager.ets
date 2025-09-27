import relationalStore from '@ohos.data.relationalStore'
import { AppConstants } from '../common/constants/AppConstants'
import { FormatUtils } from '../common/utils/FormatUtils'
import { DatabaseError } from '../common/errors/AppError'

/**
 * 数据库管理器
 * 负责数据库的创建、初始化和基本操作
 */
export class DatabaseManager {
  private static instance: DatabaseManager
  private store: relationalStore.RdbStore | null = null

  private constructor() {}

  /**
   * 获取数据库管理器单例
   */
  static getInstance(): DatabaseManager {
    if (!DatabaseManager.instance) {
      DatabaseManager.instance = new DatabaseManager()
    }
    return DatabaseManager.instance
  }

  /**
   * 初始化数据库
   * @param context 应用上下文
   */
  async initDatabase(context: Context): Promise<void> {
    try {
      const config: relationalStore.StoreConfig = {
        name: AppConstants.DATABASE_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      }

      this.store = await relationalStore.getRdbStore(context, config)
      await this.createTables()
      console.info('数据库初始化成功')
    } catch (error) {
      console.error('数据库初始化失败:', error)
      throw new DatabaseError('数据库初始化失败', JSON.stringify(error))
    }
  }

  /**
   * 创建数据表
   */
  private async createTables(): Promise<void> {
    if (!this.store) {
      throw new Error('数据库未初始化')
    }

    const tables = [
      this.getProductsTableSQL(),
      this.getSuppliersTableSQL(),
      this.getCustomersTableSQL(),
      this.getPurchaseOrdersTableSQL(),
      this.getPurchaseOrderItemsTableSQL(),
      this.getSalesOrdersTableSQL(),
      this.getSalesOrderItemsTableSQL()
    ]

    for (const sql of tables) {
      await this.store.executeSql(sql)
    }
  }

  /**
   * 获取产品表创建SQL
   */
  private getProductsTableSQL(): string {
    return `
      CREATE TABLE IF NOT EXISTS ${AppConstants.TABLES.PRODUCTS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        price REAL NOT NULL,
        stock_quantity INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    `
  }

  /**
   * 获取供应商表创建SQL
   */
  private getSuppliersTableSQL(): string {
    return `
      CREATE TABLE IF NOT EXISTS ${AppConstants.TABLES.SUPPLIERS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        contact TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    `
  }

  /**
   * 获取客户表创建SQL
   */
  private getCustomersTableSQL(): string {
    return `
      CREATE TABLE IF NOT EXISTS ${AppConstants.TABLES.CUSTOMERS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        contact TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    `
  }

  /**
   * 获取采购订单表创建SQL
   */
  private getPurchaseOrdersTableSQL(): string {
    return `
      CREATE TABLE IF NOT EXISTS ${AppConstants.TABLES.PURCHASE_ORDERS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL,
        order_date TEXT NOT NULL,
        total_amount REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (supplier_id) REFERENCES ${AppConstants.TABLES.SUPPLIERS}(id)
      )
    `
  }

  /**
   * 获取采购订单项表创建SQL
   */
  private getPurchaseOrderItemsTableSQL(): string {
    return `
      CREATE TABLE IF NOT EXISTS ${AppConstants.TABLES.PURCHASE_ORDER_ITEMS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_order_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (purchase_order_id) REFERENCES ${AppConstants.TABLES.PURCHASE_ORDERS}(id),
        FOREIGN KEY (product_id) REFERENCES ${AppConstants.TABLES.PRODUCTS}(id)
      )
    `
  }

  /**
   * 获取销售订单表创建SQL
   */
  private getSalesOrdersTableSQL(): string {
    return `
      CREATE TABLE IF NOT EXISTS ${AppConstants.TABLES.SALES_ORDERS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        order_date TEXT NOT NULL,
        total_amount REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES ${AppConstants.TABLES.CUSTOMERS}(id)
      )
    `
  }

  /**
   * 获取销售订单项表创建SQL
   */
  private getSalesOrderItemsTableSQL(): string {
    return `
      CREATE TABLE IF NOT EXISTS ${AppConstants.TABLES.SALES_ORDER_ITEMS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sales_order_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (sales_order_id) REFERENCES ${AppConstants.TABLES.SALES_ORDERS}(id),
        FOREIGN KEY (product_id) REFERENCES ${AppConstants.TABLES.PRODUCTS}(id)
      )
    `
  }

  /**
   * 获取数据库实例
   */
  getStore(): relationalStore.RdbStore | null {
    return this.store
  }

  /**
   * 执行SQL查询
   * @param sql SQL语句
   * @param bindArgs 绑定参数
   */
  async query(sql: string, bindArgs?: Array<relationalStore.ValueType>): Promise<relationalStore.ResultSet> {
    if (!this.store) {
      throw new DatabaseError('数据库未初始化')
    }
    return await this.store.querySql(sql, bindArgs)
  }

  /**
   * 执行SQL语句
   * @param sql SQL语句
   * @param bindArgs 绑定参数
   */
  async execute(sql: string, bindArgs?: Array<relationalStore.ValueType>): Promise<void> {
    if (!this.store) {
      throw new DatabaseError('数据库未初始化')
    }
    await this.store.executeSql(sql, bindArgs)
  }

  /**
   * 插入数据
   * @param tableName 表名
   * @param values 数据值
   */
  async insert(tableName: string, values: relationalStore.ValuesBucket): Promise<number> {
    if (!this.store) {
      throw new DatabaseError('数据库未初始化')
    }
    return await this.store.insert(tableName, values)
  }

  /**
   * 更新数据
   * @param tableName 表名
   * @param values 更新值
   * @param predicates 查询条件
   */
  async update(tableName: string, values: relationalStore.ValuesBucket, predicates: relationalStore.RdbPredicates): Promise<number> {
    if (!this.store) {
      throw new DatabaseError('数据库未初始化')
    }
    return await this.store.update(values, predicates)
  }

  /**
   * 删除数据
   * @param predicates 查询条件
   */
  async delete(predicates: relationalStore.RdbPredicates): Promise<number> {
    if (!this.store) {
      throw new DatabaseError('数据库未初始化')
    }
    return await this.store.delete(predicates)
  }
}