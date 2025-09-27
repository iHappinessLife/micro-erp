import { SalesOrderService } from '../service/SalesOrderService'
import { CustomerService } from '../service/CustomerService'
import { ProductService } from '../service/ProductService'
import { SalesOrder, SalesOrderFormData, SalesOrderItemFormData, Customer, Product, SalesOrderItem, CustomerFormData } from '../model/DataModels'
import { SelectOption } from '../model/SelectOption'
import { FormatUtils } from '../common/utils/FormatUtils'
import { AppConstants } from '../common/constants/AppConstants'
import { RouterManager } from '../common/router/RouterManager'
import { 
  CardComponent, 
  PrimaryButton, 
  SecondaryButton, 
  InputField, 
  NumberInputField, 
  StatusBadge, 
  LoadingIndicator, 
  EmptyState 
} from '../components/CommonComponents'

/**
 * 表单错误信息接口
 */
interface FormErrors {
  customer?: string
  items?: string
  item_0_product?: string
  item_0_quantity?: string
  item_0_price?: string
  item_1_product?: string
  item_1_quantity?: string
  item_1_price?: string
  item_2_product?: string
  item_2_quantity?: string
  item_2_price?: string
  item_3_product?: string
  item_3_quantity?: string
  item_3_price?: string
  item_4_product?: string
  item_4_quantity?: string
  item_4_price?: string
}

// 表单错误信息映射
class FormErrorMap {
  private errors: Map<string, string> = new Map()

  set(key: string, value: string): void {
    this.errors.set(key, value)
  }

  get(key: string): string | undefined {
    return this.errors.get(key)
  }

  has(key: string): boolean {
    return this.errors.has(key)
  }

  delete(key: string): void {
    this.errors.delete(key)
  }

  clear(): void {
    this.errors.clear()
  }

  size(): number {
    return this.errors.size
  }

  keys(): string[] {
    return Array.from(this.errors.keys())
  }
}



/**
 * 销售管理页面
 * 对应Web版本的销售订单管理功能
 */
@Entry
@Component
struct SalesPage {
  @State salesOrders: SalesOrder[] = []
  @State customers: Customer[] = []
  @State products: Product[] = []
  @State loading: boolean = true
  @State showAddDialog: boolean = false
  @State showEditDialog: boolean = false
  @State showDeleteDialog: boolean = false
  @State showCustomerDialog: boolean = false
  @State showInvoiceDialog: boolean = false
  @State editingOrder: SalesOrder | null = null
  @State deleteOrderId: number | null = null
  @State invoiceOrder: SalesOrder | null = null

  // 依赖注入
  @State loadingSubmit: boolean = false

  // 表单数据
  @State orderFormData: SalesOrderFormData = {
    customerId: 0,
    orderDate: FormatUtils.getCurrentDate(),
    status: AppConstants.ORDER_STATUS.PENDING,
    items: []
  }
  @State customerFormData: CustomerFormData = {
    name: '',
    contact: ''
  }
  @State formErrors: FormErrors = {}

  private salesOrderService = new SalesOrderService()
  private customerService = new CustomerService()
  private productService = new ProductService()

  aboutToAppear() {
    this.loadData()
  }

  /**
   * 加载数据
   */
  async loadData(): Promise<void> {
    try {
      this.loading = true
      const ordersResult = await this.salesOrderService.getSalesOrders()
      const customersResult = await this.customerService.getCustomers()
      const productsResult = await this.productService.getProducts()
      
      this.salesOrders = ordersResult
      this.customers = customersResult
      this.products = productsResult
    } catch (error) {
      console.error('加载数据失败:', error)
    } finally {
      this.loading = false
    }
  }

  /**
   * 显示添加订单对话框
   */
  showAddOrderDialog(): void {
    this.resetOrderForm()
    this.showAddDialog = true
  }

  /**
   * 显示编辑订单对话框
   */
  showEditOrderDialog(order: SalesOrder): void {
    this.editingOrder = order
    this.orderFormData = {
      customerId: order.customerId,
      orderDate: order.orderDate,
      status: order.status,
      items: order.items?.map(item => ({
        productId: item.productId,
        quantity: item.quantity,
        unitPrice: item.unitPrice
      } as SalesOrderItemFormData)) || []
    } as SalesOrderFormData
    this.showAddDialog = true
  }

  /**
   * 显示删除确认对话框
   */
  showDeleteConfirmDialog(orderId: number): void {
    this.deleteOrderId = orderId
    this.showDeleteDialog = true
  }

  /**
   * 显示添加客户对话框
   */
  showAddCustomerDialog(): void {
    this.customerFormData = { name: '', contact: '' } as CustomerFormData
    this.showCustomerDialog = true
  }

  /**
   * 显示发票对话框
   */
  showInvoicePreview(order: SalesOrder): void {
    this.invoiceOrder = order
    this.showInvoiceDialog = true
  }

  /**
   * 重置订单表单
   */
  resetOrderForm(): void {
    this.editingOrder = null
    this.orderFormData = {
      customerId: 0,
      orderDate: new Date().toISOString().split('T')[0],
      items: []
    } as SalesOrderFormData
  }

  /**
   * 添加订单项
   */
  addOrderItem(): void {
    this.orderFormData.items.push({
      productId: 0,
      quantity: 1,
      unitPrice: 0
    } as SalesOrderItemFormData)
  }

  /**
   * 删除订单项
   */
  removeOrderItem(index: number): void {
    this.orderFormData.items.splice(index, 1)
  }

  /**
   * 验证订单表单
   */
  validateOrderForm(): boolean {
    this.formErrors = {}
    
    if (this.orderFormData.customerId === 0) {
      this.formErrors.customer = '请选择客户'
    }
    
    if (this.orderFormData.items.length === 0) {
      this.formErrors.items = '请至少添加一个产品'
    }

    for (let i = 0; i < this.orderFormData.items.length; i++) {
      const item: SalesOrderItemFormData = this.orderFormData.items[i]
      if (item.productId === 0) {
        // 使用硬编码方式设置错误信息
        if (i === 0) this.formErrors.item_0_product = '请选择产品'
        if (i === 1) this.formErrors.item_1_product = '请选择产品'
        if (i === 2) this.formErrors.item_2_product = '请选择产品'
        if (i === 3) this.formErrors.item_3_product = '请选择产品'
        if (i === 4) this.formErrors.item_4_product = '请选择产品'
      }
      if (item.quantity <= 0) {
        if (i === 0) this.formErrors.item_0_quantity = '数量必须大于0'
        if (i === 1) this.formErrors.item_1_quantity = '数量必须大于0'
        if (i === 2) this.formErrors.item_2_quantity = '数量必须大于0'
        if (i === 3) this.formErrors.item_3_quantity = '数量必须大于0'
        if (i === 4) this.formErrors.item_4_quantity = '数量必须大于0'
      }
      if (item.unitPrice <= 0) {
        if (i === 0) this.formErrors.item_0_price = '单价必须大于0'
        if (i === 1) this.formErrors.item_1_price = '单价必须大于0'
        if (i === 2) this.formErrors.item_2_price = '单价必须大于0'
        if (i === 3) this.formErrors.item_3_price = '单价必须大于0'
        if (i === 4) this.formErrors.item_4_price = '单价必须大于0'
      }
    }

    // 手动检查是否有错误
    const hasErrors = this.formErrors.customer !== undefined ||
                     this.formErrors.items !== undefined ||
                     this.formErrors.item_0_product !== undefined ||
                     this.formErrors.item_0_quantity !== undefined ||
                     this.formErrors.item_0_price !== undefined ||
                     this.formErrors.item_1_product !== undefined ||
                     this.formErrors.item_1_quantity !== undefined ||
                     this.formErrors.item_1_price !== undefined ||
                     this.formErrors.item_2_product !== undefined ||
                     this.formErrors.item_2_quantity !== undefined ||
                     this.formErrors.item_2_price !== undefined ||
                     this.formErrors.item_3_product !== undefined ||
                     this.formErrors.item_3_quantity !== undefined ||
                     this.formErrors.item_3_price !== undefined ||
                     this.formErrors.item_4_product !== undefined ||
                     this.formErrors.item_4_quantity !== undefined ||
                     this.formErrors.item_4_price !== undefined
    return !hasErrors
  }

  /**
   * 提交订单表单
   */
  async submitOrderForm(): Promise<void> {
    if (!this.validateOrderForm()) {
      return
    }

    try {
      this.loadingSubmit = true
      
      if (this.editingOrder && this.editingOrder.id) {
        // 编辑功能需要先删除再创建（简化实现）
        await this.salesOrderService.deleteSalesOrder(this.editingOrder.id)
        await this.salesOrderService.createSalesOrder(this.orderFormData)
      } else {
        await this.salesOrderService.createSalesOrder(this.orderFormData)
      }

      this.showAddDialog = false
      this.showEditDialog = false
      this.resetOrderForm()
      await this.loadData()
    } catch (error) {
      console.error('保存销售订单失败:', error)
    } finally {
      this.loadingSubmit = false
    }
  }

  /**
   * 提交客户表单
   */
  async submitCustomerForm(): Promise<void> {
    if (!this.customerFormData.name.trim()) {
      return
    }

    try {
      await this.customerService.createCustomer(this.customerFormData)
      this.showCustomerDialog = false
      this.customerFormData = {
        name: '',
        contact: ''
      } as CustomerFormData
      
      // 重新加载客户列表
      this.customers = await this.customerService.getCustomers()
    } catch (error) {
      console.error('保存客户失败:', error)
    }
  }

  /**
   * 删除销售订单
   */
  async deleteOrder(): Promise<void> {
    if (!this.deleteOrderId) return

    try {
      await this.salesOrderService.deleteSalesOrder(this.deleteOrderId)
      // 从UI中移除
      this.salesOrders = this.salesOrders.filter(order => order.id !== this.deleteOrderId)
      this.showDeleteDialog = false
      this.deleteOrderId = null
    } catch (error) {
      console.error('删除销售订单失败:', error)
    }
  }

  /**
   * 更新订单状态
   */
  async updateOrderStatus(orderId: number, status: string): Promise<void> {
    try {
      await this.salesOrderService.updateSalesOrderStatus(orderId, status)
      await this.loadData()
    } catch (error) {
      console.error('更新订单状态失败:', error)
    }
  }

  /**
   * 获取状态显示文本
   */
  getStatusText(status: string): string {
    switch (status) {
      case AppConstants.ORDER_STATUS.PENDING:
        return '待处理'
      case AppConstants.ORDER_STATUS.SHIPPED:
        return '已发货'
      case AppConstants.ORDER_STATUS.DELIVERED:
        return '已送达'
      case AppConstants.ORDER_STATUS.CANCELLED:
        return '已取消'
      default:
        return status
    }
  }

  /**
   * 获取状态类型
   */
  getStatusType(status: string): 'success' | 'warning' | 'error' | 'info' {
    switch (status) {
      case AppConstants.ORDER_STATUS.DELIVERED:
        return 'success'
      case AppConstants.ORDER_STATUS.SHIPPED:
        return 'info'
      case AppConstants.ORDER_STATUS.CANCELLED:
        return 'error'
      default:
        return 'warning'
    }
  }

  build() {
    Navigation() {
      Column({ space: 16 }) {
        // 标题栏
        Row() {
          Text('鸿蒙Next 进销存系统')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 8 })
        .justifyContent(FlexAlign.Center)

        // 菜单栏
        Row({ space: 16 }) {
          Button('库存')
            .backgroundColor(Color.Transparent)
            .fontColor('#666666')
            .borderRadius(8)
            .fontSize(14)
            .border({ width: 1, color: '#e0e0e0' })
            .layoutWeight(1)
            .onClick(() => {
              RouterManager.navigateToInventory()
            })
          
          Button('采购')
            .backgroundColor(Color.Transparent)
            .fontColor('#666666')
            .borderRadius(8)
            .fontSize(14)
            .border({ width: 1, color: '#e0e0e0' })
            .layoutWeight(1)
            .onClick(() => {
              RouterManager.navigateToPurchase()
            })
          
          Button('销售')
            .backgroundColor('#1976d2')
            .fontColor(Color.White)
            .borderRadius(8)
            .fontSize(14)
            .layoutWeight(1)
          
          Button('报表')
            .backgroundColor(Color.Transparent)
            .fontColor('#666666')
            .borderRadius(8)
            .fontSize(14)
            .border({ width: 1, color: '#e0e0e0' })
            .layoutWeight(1)
            .onClick(() => {
              RouterManager.navigateToReports()
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })

        if (this.loading) {
          LoadingIndicator({ text: '加载中...' })
        } else {
          Scroll() {
            Column({ space: 16 }) {
              // 操作按钮区域
              Row({ space: 12 }) {
                Button('添加销售订单')
                  .height(40)
                  .backgroundColor('#4caf50')
                  .fontColor(Color.White)
                  .borderRadius(8)
                  .onClick(() => {
                    this.showAddOrderDialog()
                  })

                Button('添加客户')
                  .height(40)
                  .backgroundColor('#2196f3')
                  .fontColor(Color.White)
                  .borderRadius(8)
                  .onClick(() => {
                    this.showAddCustomerDialog()
                  })
              }
              .width('100%')

              // 销售订单列表
              CardComponent({ title: '销售订单列表' }) {
                if (this.salesOrders.length === 0) {
                  EmptyState({ 
                    text: '暂无销售订单',
                    actionText: '添加订单',
                    onAction: () => this.showAddOrderDialog()
                  })
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('订单号').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('客户').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(2)
                      Text('订单日期').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('总金额').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('状态').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('操作').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(2)
                    }
                    .width('100%')
                    .padding(8)
                    .backgroundColor('#f5f5f5')
                    .borderRadius(4)

                    // 订单行
                    ForEach(this.salesOrders, (order: SalesOrder) => {
                      Row() {
                        Text(`#${order.id}`)
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(order.customer?.name || '')
                          .fontSize(14)
                          .layoutWeight(2)

                        Text(FormatUtils.formatDate(order.orderDate))
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(order.totalAmount))
                          .fontSize(14)
                          .layoutWeight(1)

                        StatusBadge({
                          status: this.getStatusText(order.status),
                          type: this.getStatusType(order.status)
                        })
                        .layoutWeight(1)

                        Row({ space: 4 }) {
                          if (order.status === AppConstants.ORDER_STATUS.PENDING) {
                            Button('发货')
                              .fontSize(10)
                              .height(24)
                              .backgroundColor('#4caf50')
                              .fontColor(Color.White)
                              .borderRadius(4)
                              .onClick(() => {
                                if (order.id) {
                                  this.updateOrderStatus(order.id, AppConstants.ORDER_STATUS.SHIPPED)
                                }
                              })
                          }

                          if (order.status === AppConstants.ORDER_STATUS.SHIPPED) {
                            Button('送达')
                              .fontSize(10)
                              .height(24)
                              .backgroundColor('#2196f3')
                              .fontColor(Color.White)
                              .borderRadius(4)
                              .onClick(() => {
                                if (order.id) {
                                  this.updateOrderStatus(order.id, AppConstants.ORDER_STATUS.DELIVERED)
                                }
                              })
                          }

                          Button('发票')
                            .fontSize(10)
                            .height(24)
                            .backgroundColor('#ff9800')
                            .fontColor(Color.White)
                            .borderRadius(4)
                            .onClick(() => {
                              this.showInvoicePreview(order)
                            })

                          Button('删除')
                            .fontSize(10)
                            .height(24)
                            .backgroundColor('#f44336')
                            .fontColor(Color.White)
                            .borderRadius(4)
                            .onClick(() => {
                              if (order.id) {
                                this.showDeleteConfirmDialog(order.id)
                              }
                            })
                        }
                        .layoutWeight(2)
                      }
                      .width('100%')
                      .padding(8)
                      .border({ width: { bottom: 1 }, color: '#e0e0e0' })
                    })
                  }
                }
              }
            }
            .padding(16)
          }
          .scrollable(ScrollDirection.Vertical)
          .scrollBar(BarState.Auto)
        }
      }
    }
    .title('销售管理')
    .titleMode(NavigationTitleMode.Mini)
    .bindSheet($$this.showAddDialog, this.AddOrderDialog(), {
      height: 600,
      dragBar: true
    })
    .bindSheet($$this.showEditDialog, this.EditOrderDialog(), {
      height: 600,
      dragBar: true
    })
    .bindSheet($$this.showDeleteDialog, this.DeleteConfirmDialog(), {
      height: 200,
      dragBar: true
    })
    .bindSheet($$this.showCustomerDialog, this.AddCustomerDialog(), {
      height: 300,
      dragBar: true
    })
    .bindSheet($$this.showInvoiceDialog, this.InvoiceDialog(), {
      height: 500,
      dragBar: true
    })
  }

  /**
   * 添加订单对话框
   */
  @Builder AddOrderDialog() {
    Column({ space: 16 }) {
      Text('添加销售订单')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      // 客户选择
      Column({ space: 4 }) {
        Text('客户 *')
          .fontSize(14)
          .fontColor('#333333')
          .width('100%')

        Select(this.customers.filter(c => c.id).map((c: Customer) => {
          return { value: c.id!.toString(), text: c.name } as SelectOption
        }))
          .selected(0)
          .value('请选择客户')
          .onSelect((index: number) => {
            const selectedCustomer = this.customers.filter(c => c.id)[index]
            if (selectedCustomer && selectedCustomer.id) {
              this.orderFormData.customerId = selectedCustomer.id
            }
          })
      }

      // 订单日期
      InputField({
        label: '订单日期',
        value: this.orderFormData.orderDate,
        required: true,
        onValueChange: (value: string) => {
          this.orderFormData.orderDate = value
        }
      })

      // 订单项
      Column({ space: 8 }) {
        Row() {
          Text('订单项 *')
            .fontSize(14)
            .fontColor('#333333')
          
          Blank()
          
          Button('添加产品')
            .fontSize(12)
            .height(28)
            .backgroundColor('#4caf50')
            .fontColor(Color.White)
            .borderRadius(4)
            .onClick(() => {
              this.addOrderItem()
            })
        }
        .width('100%')

        ForEach(this.orderFormData.items, (item: SalesOrderItemFormData, index: number) => {
          Column({ space: 8 }) {
            Row({ space: 8 }) {
              // 产品选择
              Select(this.products.filter(p => p.id).map((p: Product) => {
                return { value: p.id!.toString(), text: p.name } as SelectOption
              }))
                .layoutWeight(2)
                .height(32)
                .selected(0)
                .value('选择产品')
                .layoutWeight(2)
                .onSelect((productIndex: number) => {
                  const selectedProduct = this.products.filter(p => p.id)[productIndex]
                  if (selectedProduct && selectedProduct.id) {
                    this.orderFormData.items[index].productId = selectedProduct.id
                    this.orderFormData.items[index].unitPrice = selectedProduct.price
                  }
                })

              // 数量
              TextInput({ 
                placeholder: '数量',
                text: item.quantity.toString()
              })
                .layoutWeight(1)
                .height(32)
                .type(InputType.Number)
                .onChange((value: string) => {
                  this.orderFormData.items[index].quantity = parseInt(value) || 1
                })

              // 单价
              TextInput({ 
                placeholder: '单价',
                text: item.unitPrice.toString()
              })
                .layoutWeight(1)
                .height(32)
                .type(InputType.Number)
                .onChange((value: string) => {
                  this.orderFormData.items[index].unitPrice = parseFloat(value) || 0
                })

              // 删除按钮
              Button('删除')
                .fontSize(10)
                .height(32)
                .backgroundColor('#f44336')
                .fontColor(Color.White)
                .borderRadius(4)
                .onClick(() => {
                  this.removeOrderItem(index)
                })
            }
          }
        })
      }

      Row({ space: 12 }) {
        SecondaryButton({
          text: '取消',
          onButtonClick: () => {
            this.showAddDialog = false
            this.resetOrderForm()
          }
        })
        .layoutWeight(1)

        PrimaryButton({
          text: '保存',
          loading: this.loadingSubmit,
          onButtonClick: () => {
            this.submitOrderForm()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(16)
    .width('100%')
  }

  /**
   * 编辑订单对话框
   */
  @Builder EditOrderDialog() {
    // 与添加对话框类似，这里简化处理
    this.AddOrderDialog()
  }

  /**
   * 删除确认对话框
   */
  @Builder DeleteConfirmDialog() {
    Column({ space: 16 }) {
      Text('确认删除')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      Text('确定要删除这个销售订单吗？此操作不可撤销，库存将会恢复。')
        .fontSize(14)
        .fontColor('#666666')
        .width('100%')

      Row({ space: 12 }) {
        SecondaryButton({
          text: '取消',
          onButtonClick: () => {
            this.showDeleteDialog = false
            this.deleteOrderId = null
          }
        })
        .layoutWeight(1)

        Button('删除')
          .layoutWeight(1)
          .height(40)
          .backgroundColor('#f44336')
          .fontColor(Color.White)
          .borderRadius(8)
          .onClick(() => {
            this.deleteOrder()
          })
      }
      .width('100%')
    }
    .padding(16)
    .width('100%')
  }

  /**
   * 添加客户对话框
   */
  @Builder AddCustomerDialog() {
    Column({ space: 16 }) {
      Text('添加客户')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      InputField({
        label: '客户名称',
        placeholder: '请输入客户名称',
        value: this.customerFormData.name,
        required: true,
        onValueChange: (value: string) => {
          this.customerFormData.name = value
        }
      })

      InputField({
        label: '联系方式',
        placeholder: '请输入联系方式',
        value: this.customerFormData.contact,
        onValueChange: (value: string) => {
          this.customerFormData.contact = value
        }
      })

      Row({ space: 12 }) {
        SecondaryButton({
          text: '取消',
          onButtonClick: () => {
            this.showCustomerDialog = false
          }
        })
        .layoutWeight(1)

        PrimaryButton({
          text: '保存',
          onButtonClick: () => {
            this.submitCustomerForm()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(16)
    .width('100%')
  }

  /**
   * 发票预览对话框
   */
  @Builder InvoiceDialog() {
    if (this.invoiceOrder) {
      Column({ space: 16 }) {
        Text('销售发票')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .width('100%')

        // 发票头部信息
        Column({ space: 8 }) {
          Row() {
            Text('订单号:').fontSize(14).fontWeight(FontWeight.Medium)
            Text(`#${this.invoiceOrder.id}`).fontSize(14)
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)

          Row() {
            Text('客户:').fontSize(14).fontWeight(FontWeight.Medium)
            Text(this.invoiceOrder.customer?.name || '').fontSize(14)
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)

          Row() {
            Text('日期:').fontSize(14).fontWeight(FontWeight.Medium)
            Text(FormatUtils.formatDate(this.invoiceOrder.orderDate)).fontSize(14)
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
        }
        .padding(16)
        .backgroundColor('#f5f5f5')
        .borderRadius(8)

        // 发票明细
        Column({ space: 8 }) {
          Text('订单明细')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)

          // 表头
          Row() {
            Text('产品').fontSize(12).fontWeight(FontWeight.Bold).layoutWeight(2)
            Text('数量').fontSize(12).fontWeight(FontWeight.Bold).layoutWeight(1)
            Text('单价').fontSize(12).fontWeight(FontWeight.Bold).layoutWeight(1)
            Text('小计').fontSize(12).fontWeight(FontWeight.Bold).layoutWeight(1)
          }
          .width('100%')
          .padding(8)
          .backgroundColor('#e0e0e0')

          // 明细行
          ForEach(this.invoiceOrder.items || [], (item: SalesOrderItem) => {
            Row() {
              Text(item.product?.name || '').fontSize(12).layoutWeight(2)
              Text(item.quantity.toString()).fontSize(12).layoutWeight(1)
              Text(FormatUtils.formatCurrency(item.unitPrice)).fontSize(12).layoutWeight(1)
              Text(FormatUtils.formatCurrency(item.quantity * item.unitPrice)).fontSize(12).layoutWeight(1)
            }
            .width('100%')
            .padding(8)
            .border({ width: { bottom: 1 }, color: '#e0e0e0' })
          })

          // 总计
          Row() {
            Text('总计:').fontSize(16).fontWeight(FontWeight.Bold)
            Text(FormatUtils.formatCurrency(this.invoiceOrder.totalAmount))
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1976d2')
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .padding(16)
          .backgroundColor('#f5f5f5')
          .borderRadius(8)
        }

        Button('关闭')
          .width('100%')
          .height(40)
          .backgroundColor('#1976d2')
          .fontColor(Color.White)
          .borderRadius(8)
          .onClick(() => {
            this.showInvoiceDialog = false
            this.invoiceOrder = null
          })
      }
      .padding(16)
      .width('100%')
    }
  }
}