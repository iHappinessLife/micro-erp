import { PurchaseOrderService } from '../service/PurchaseOrderService'
import { SupplierService } from '../service/SupplierService'
import { ProductService } from '../service/ProductService'
import { PurchaseOrder, PurchaseOrderFormData, PurchaseOrderItemFormData, Supplier, Product, PurchaseOrderItem, SupplierFormData } from '../model/DataModels'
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
  supplier?: string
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



/**
 * 采购管理页面
 * 对应Web版本的采购订单管理功能
 */
@Entry
@Component
struct PurchasePage {
  @State purchaseOrders: PurchaseOrder[] = []
  @State suppliers: Supplier[] = []
  @State products: Product[] = []
  @State loading: boolean = true
  @State showAddDialog: boolean = false
  @State showEditDialog: boolean = false
  @State showDeleteDialog: boolean = false
  @State showSupplierDialog: boolean = false
  @State editingOrder: PurchaseOrder | null = null
  @State deleteOrderId: number | null = null
  @State deletingOrder: PurchaseOrder | null = null
  @State loadingSubmit: boolean = false

  // 表单数据
  @State orderFormData: PurchaseOrderFormData = {
    supplierId: 0,
    orderDate: FormatUtils.getCurrentDate(),
    status: AppConstants.ORDER_STATUS.PENDING,
    items: []
  }
  @State supplierFormData: SupplierFormData = {
    name: '',
    contact: ''
  }
  @State formErrors: FormErrors = {}

  private purchaseOrderService = new PurchaseOrderService()
  private supplierService = new SupplierService()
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
      const ordersResult = await this.purchaseOrderService.getPurchaseOrders()
      const suppliersResult = await this.supplierService.getSuppliers()
      const productsResult = await this.productService.getProducts()
      this.purchaseOrders = ordersResult
      this.suppliers = suppliersResult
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
  showEditOrderDialog(order: PurchaseOrder): void {
    this.editingOrder = order
    this.orderFormData = {
      supplierId: order.supplierId,
      orderDate: order.orderDate,
      status: order.status,
      items: order.items?.map(item => ({
        productId: item.productId,
        quantity: item.quantity,
        unitPrice: item.unitPrice
      } as PurchaseOrderItemFormData)) || []
    } as PurchaseOrderFormData
    this.showAddDialog = true
  }

  /**
   * 显示删除确认对话框
   */
  showDeleteConfirmDialog(orderId: number): void {
    const order = this.purchaseOrders.find(o => o.id === orderId)
    if (order) {
      this.deletingOrder = order
      this.showDeleteDialog = true
    }
  }

  /**
   * 显示添加供应商对话框
   */
  showAddSupplierDialog(): void {
    this.supplierFormData = {
      name: '',
      contact: ''
    } as SupplierFormData
    this.showSupplierDialog = true
  }

  /**
   * 重置订单表单
   */
  resetOrderForm(): void {
    this.editingOrder = null
    this.orderFormData = {
      supplierId: 0,
      orderDate: new Date().toISOString().split('T')[0],
      items: []
    } as PurchaseOrderFormData
  }

  /**
   * 添加订单项
   */
  addOrderItem(): void {
    this.orderFormData.items.push({
      productId: 0,
      quantity: 1,
      unitPrice: 0
    } as PurchaseOrderItemFormData)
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
    
    if (this.orderFormData.supplierId === 0) {
      this.formErrors.supplier = '请选择供应商'
    }
    
    if (this.orderFormData.items.length === 0) {
      this.formErrors.items = '请至少添加一个产品'
    }

    for (let i = 0; i < this.orderFormData.items.length; i++) {
      const item: PurchaseOrderItemFormData = this.orderFormData.items[i]
      if (item.productId === 0) {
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

    return Object.keys(this.formErrors).length === 0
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
      
      if (this.editingOrder) {
        // 编辑功能需要先删除再创建（简化实现）
        if (this.editingOrder.id) {
          await this.purchaseOrderService.deletePurchaseOrder(this.editingOrder.id)
        }
        await this.purchaseOrderService.createPurchaseOrder(this.orderFormData)
      } else {
        await this.purchaseOrderService.createPurchaseOrder(this.orderFormData)
      }

      this.showAddDialog = false
      this.showEditDialog = false
      this.resetOrderForm()
      await this.loadData()
    } catch (error) {
      console.error('保存采购订单失败:', error)
    } finally {
      this.loadingSubmit = false
    }
  }

  /**
   * 提交供应商表单
   */
  async submitSupplierForm(): Promise<void> {
    if (!this.supplierFormData.name.trim()) {
      return
    }

    try {
      await this.supplierService.createSupplier(this.supplierFormData)
      this.showSupplierDialog = false
      this.supplierFormData = {
        name: '',
        contact: ''
      } as SupplierFormData
      
      // 重新加载供应商列表
      this.suppliers = await this.supplierService.getSuppliers()
    } catch (error) {
      console.error('保存供应商失败:', error)
    }
  }

  /**
   * 删除采购订单
   */
  async deleteOrder(): Promise<void> {
    if (!this.deletingOrder || !this.deletingOrder.id) return

    try {
      await this.purchaseOrderService.deletePurchaseOrder(this.deletingOrder.id)
      this.showDeleteDialog = false
      this.deletingOrder = null
      await this.loadData()
    } catch (error) {
      console.error('删除采购订单失败:', error)
    }
  }

  /**
   * 更新订单状态
   */
  async updateOrderStatus(orderId: number, status: string): Promise<void> {
    try {
      await this.purchaseOrderService.updatePurchaseOrderStatus(orderId, status)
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
      case AppConstants.ORDER_STATUS.RECEIVED:
        return '已收货'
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
      case AppConstants.ORDER_STATUS.RECEIVED:
        return 'success'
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
            .backgroundColor('#1976d2')
            .fontColor(Color.White)
            .borderRadius(8)
            .fontSize(14)
            .layoutWeight(1)
          
          Button('销售')
            .backgroundColor(Color.Transparent)
            .fontColor('#666666')
            .borderRadius(8)
            .fontSize(14)
            .border({ width: 1, color: '#e0e0e0' })
            .layoutWeight(1)
            .onClick(() => {
              RouterManager.navigateToSales()
            })
          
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
                Button('添加采购订单')
                  .height(40)
                  .backgroundColor('#4caf50')
                  .fontColor(Color.White)
                  .borderRadius(8)
                  .onClick(() => {
                    this.showAddOrderDialog()
                  })

                Button('添加供应商')
                  .height(40)
                  .backgroundColor('#2196f3')
                  .fontColor(Color.White)
                  .borderRadius(8)
                  .onClick(() => {
                    this.showAddSupplierDialog()
                  })
              }
              .width('100%')

              // 采购订单列表
              CardComponent({ title: '采购订单列表' }) {
                if (this.purchaseOrders.length === 0) {
                  EmptyState({ 
                    text: '暂无采购订单',
                    actionText: '添加订单',
                    onAction: () => this.showAddOrderDialog()
                  })
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('订单号').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('供应商').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(2)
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
                    ForEach(this.purchaseOrders, (order: PurchaseOrder) => {
                      Row() {
                        Text(`#${order.id}`)
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(order.supplier?.name || '')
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
                            Button('收货')
                              .fontSize(10)
                              .height(24)
                              .backgroundColor('#4caf50')
                              .fontColor(Color.White)
                              .borderRadius(4)
                              .onClick(() => {
                                if (order.id) {
                                  this.updateOrderStatus(order.id, AppConstants.ORDER_STATUS.RECEIVED)
                                }
                              })
                          }

                          Button('编辑')
                            .fontSize(10)
                            .height(24)
                            .backgroundColor('#2196f3')
                            .fontColor(Color.White)
                            .borderRadius(4)
                            .onClick(() => {
                              this.showEditOrderDialog(order)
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
    .title('采购管理')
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
    .bindSheet($$this.showSupplierDialog, this.AddSupplierDialog(), {
      height: 300,
      dragBar: true
    })
  }

  /**
   * 添加订单对话框
   */
  @Builder AddOrderDialog() {
    Column({ space: 16 }) {
      Text('添加采购订单')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      // 供应商选择
      Column({ space: 4 }) {
        Text('供应商 *')
          .fontSize(14)
          .fontColor('#333333')
          .width('100%')

        Select(this.suppliers.filter(s => s.id).map((s: Supplier) => {
          return { value: s.id!.toString(), text: s.name } as SelectOption
        }))
          .selected(0)
          .value('请选择供应商')
          .onSelect((index: number) => {
            const selectedSupplier = this.suppliers.filter(s => s.id)[index]
            if (selectedSupplier && selectedSupplier.id) {
              this.orderFormData.supplierId = selectedSupplier.id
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

        ForEach(this.orderFormData.items, (item: PurchaseOrderItemFormData, index: number) => {
          Column({ space: 8 }) {
            Row({ space: 8 }) {
              // 产品选择
              Select(this.products.filter(p => p.id).map((p: Product) => {
                return { value: p.id!.toString(), text: p.name } as SelectOption
              }))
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

      Text('确定要删除这个采购订单吗？此操作不可撤销。')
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
   * 添加供应商对话框
   */
  @Builder AddSupplierDialog() {
    Column({ space: 16 }) {
      Text('添加供应商')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      InputField({
        label: '供应商名称',
        placeholder: '请输入供应商名称',
        value: this.supplierFormData.name,
        required: true,
        onValueChange: (value: string) => {
          this.supplierFormData.name = value
        }
      })

      InputField({
        label: '联系方式',
        placeholder: '请输入联系方式',
        value: this.supplierFormData.contact,
        onValueChange: (value: string) => {
          this.supplierFormData.contact = value
        }
      })

      Row({ space: 12 }) {
        SecondaryButton({
          text: '取消',
          onButtonClick: () => {
            this.showSupplierDialog = false
          }
        })
        .layoutWeight(1)

        PrimaryButton({
          text: '保存',
          onButtonClick: () => {
            this.submitSupplierForm()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(16)
    .width('100%')
  }
}