import { OrderStatus } from '../common/constants/AppConstants'

/**
 * 产品数据模型
 */
export interface Product {
  id?: number
  name: string
  description?: string
  price: number
  stockQuantity: number
  createdAt: string
  updatedAt: string
}

/**
 * 供应商数据模型
 */
export interface Supplier {
  id?: number
  name: string
  contact?: string
  createdAt: string
  updatedAt: string
}

/**
 * 客户数据模型
 */
export interface Customer {
  id?: number
  name: string
  contact?: string
  createdAt: string
  updatedAt: string
}

/**
 * 采购订单数据模型
 */
export interface PurchaseOrder {
  id?: number
  supplierId: number
  orderDate: string
  totalAmount: number
  status: string
  createdAt: string
  updatedAt: string
  supplier?: Supplier
  items?: PurchaseOrderItem[]
}

/**
 * 采购订单项数据模型
 */
export interface PurchaseOrderItem {
  id?: number
  purchaseOrderId: number
  productId: number
  quantity: number
  unitPrice: number
  createdAt: string
  updatedAt: string
  product?: Product
}

/**
 * 销售订单数据模型
 */
export interface SalesOrder {
  id?: number
  customerId: number
  orderDate: string
  totalAmount: number
  status: string
  createdAt: string
  updatedAt: string
  customer?: Customer
  items?: SalesOrderItem[]
}

/**
 * 销售订单项数据模型
 */
export interface SalesOrderItem {
  id?: number
  salesOrderId: number
  productId: number
  quantity: number
  unitPrice: number
  createdAt: string
  updatedAt: string
  product?: Product
}

/**
 * 库存汇总数据模型
 */
export interface InventorySummary {
  totalProducts: number
  totalValue: number
  lowStockProducts: number
  outOfStockProducts: number
}

/**
 * 销售汇总数据模型
 */
export interface SalesSummary {
  period: string
  totalSales: number
  totalOrders: number
  averageOrderValue: number
}

/**
 * 损益报表数据模型
 */
export interface ProfitLoss {
  period: string
  revenue: number
  cost: number
  profit: number
  margin: number
}

/**
 * 表单数据模型
 */
export interface ProductFormData {
  name: string
  description?: string
  price: number
  stockQuantity?: number
}

export interface SupplierFormData {
  name: string
  contact?: string
}

export interface CustomerFormData {
  name: string
  contact?: string
}

export interface PurchaseOrderItemFormData {
  productId: number
  quantity: number
  unitPrice: number
}

export interface PurchaseOrderFormData {
  supplierId: number
  orderDate: string
  status?: string
  items: PurchaseOrderItemFormData[]
}

export interface SalesOrderItemFormData {
  productId: number
  quantity: number
  unitPrice: number
}

export interface SalesOrderFormData {
  customerId: number
  orderDate: string
  status?: string
  items: SalesOrderItemFormData[]
}

/**
 * 热销产品数据模型
 */
export interface TopSellingProduct {
  productId: number
  productName: string
  totalQuantity: number
  totalRevenue: number
}

/**
 * 优质客户数据模型
 */
export interface TopCustomer {
  customerId: number
  customerName: string
  totalOrders: number
  totalRevenue: number
}

/**
 * 库存预警产品数据模型
 */
export interface LowStockProduct {
  productId: number
  productName: string
  currentStock: number
  stockValue: number
}

/**
 * 销售统计数据模型
 */
export interface SalesStatistics {
  totalSales: number
  totalOrders: number
  averageOrderValue: number
}

/**
 * 热销产品数据模型
 */
export interface TopProduct {
  productId: number
  productName: string
  totalQuantity: number
  totalRevenue: number
}

/**
 * 日期范围数据模型
 */
export interface DateRange {
  startDate: string
  endDate: string
}