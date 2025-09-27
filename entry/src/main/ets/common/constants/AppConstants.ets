/**
 * 订单状态枚举
 */
export enum OrderStatus {
  PENDING = 'pending',
  RECEIVED = 'received',
  SHIPPED = 'shipped',
  DELIVERED = 'delivered',
  CANCELLED = 'cancelled'
}

/**
 * 页面路由接口
 */
export interface PageRoutes {
  INDEX: string
  INVENTORY: string
  PURCHASES: string
  SALES: string
  REPORTS: string
}

/**
 * 表格名称接口
 */
export interface TableNames {
  PRODUCTS: string
  SUPPLIERS: string
  CUSTOMERS: string
  PURCHASE_ORDERS: string
  PURCHASE_ORDER_ITEMS: string
  SALES_ORDERS: string
  SALES_ORDER_ITEMS: string
}

/**
 * 货币格式化配置接口
 */
export interface CurrencyConfig {
  LOCALE: string
  CURRENCY: string
  MAX_FRACTION_DIGITS: number
}

/**
 * 应用常量定义
 * 定义应用中使用的各种常量，包括数据库配置、状态枚举等
 */
export class AppConstants {
  // 数据库相关常量
  static readonly DATABASE_NAME: string = 'micro_erp.db'
  static readonly DATABASE_VERSION: number = 1

  // 订单状态枚举
  static readonly ORDER_STATUS = OrderStatus

  // 页面路由常量
  static readonly PAGES: PageRoutes = {
    INDEX: 'pages/Index',
    INVENTORY: 'pages/InventoryPage',
    PURCHASES: 'pages/PurchasePage',
    SALES: 'pages/SalesPage',
    REPORTS: 'pages/ReportsPage'
  }

  // 表格名称常量
  static readonly TABLES: TableNames = {
    PRODUCTS: 'products',
    SUPPLIERS: 'suppliers',
    CUSTOMERS: 'customers',
    PURCHASE_ORDERS: 'purchase_orders',
    PURCHASE_ORDER_ITEMS: 'purchase_order_items',
    SALES_ORDERS: 'sales_orders',
    SALES_ORDER_ITEMS: 'sales_order_items'
  }

  // 货币格式化配置
  static readonly CURRENCY_CONFIG: CurrencyConfig = {
    LOCALE: 'zh-CN',
    CURRENCY: 'CNY',
    MAX_FRACTION_DIGITS: 2
  }
}