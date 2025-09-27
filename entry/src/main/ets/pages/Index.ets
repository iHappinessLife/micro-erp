import { ProductService } from '../service/ProductService'
import { Product, ProductFormData, InventorySummary } from '../model/DataModels'
import { FormatUtils } from '../common/utils/FormatUtils'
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
  name?: string
  price?: string
  description?: string
  stockQuantity?: string
}

/**
 * 库存管理主页面
 * 对应Web版本的产品管理功能
 */
@Entry
@Component
struct Index {
  @State products: Product[] = []
  @State summary: InventorySummary | null = null
  @State searchTerm: string = ''
  @State loading: boolean = true
  @State showAddDialog: boolean = false
  @State showEditDialog: boolean = false
  @State editingProduct: Product | null = null
  @State showDeleteDialog: boolean = false
  @State deleteProductId: number | null = null
  @State loadingSubmit: boolean = false

  // 表单数据
  @State formData: ProductFormData = {
    name: '',
    description: '',
    price: 0,
    stockQuantity: 0
  }
  @State formErrors: FormErrors = {}

  private productService = new ProductService()

  aboutToAppear(): void {
    this.loadData()
  }

  /**
   * 加载数据
   */
  async loadData(): Promise<void> {
    try {
      this.loading = true
      const productsResult = await this.productService.getProducts(this.searchTerm)
      const summaryResult = await this.productService.getInventorySummary()
      
      this.products = productsResult
      this.summary = summaryResult
    } catch (error) {
      console.error('加载数据失败:', error)
    } finally {
      this.loading = false
    }
  }

  /**
   * 搜索产品
   */
  async searchProducts(): Promise<void> {
    await this.loadData()
  }

  /**
   * 显示添加对话框
   */
  showAddProductDialog(): void {
    this.resetForm()
    this.showAddDialog = true
  }

  /**
   * 显示编辑对话框
   */
  showEditProductDialog(product: Product): void {
    this.editingProduct = product
    this.formData = {
      name: product.name,
      description: product.description || '',
      price: product.price,
      stockQuantity: product.stockQuantity
    }
    this.showEditDialog = true
  }

  /**
   * 显示删除确认对话框
   */
  showDeleteConfirmDialog(productId: number): void {
    this.deleteProductId = productId
    this.showDeleteDialog = true
  }

  /**
   * 重置表单
   */
  resetForm(): void {
    this.formData = {
      name: '',
      description: '',
      price: 0,
      stockQuantity: 0
    }
    this.formErrors = {}
    this.editingProduct = null
  }

  /**
   * 验证表单
   */
  validateForm(): boolean {
    this.formErrors = {}
    
    if (!this.formData.name.trim()) {
      this.formErrors.name = '产品名称不能为空'
    }
    
    if (this.formData.price <= 0) {
      this.formErrors.price = '价格必须大于0'
    }

    return Object.keys(this.formErrors).length === 0
  }

  /**
   * 提交表单
   */
  async submitForm(): Promise<void> {
    if (!this.validateForm()) {
      return
    }

    try {
      this.loadingSubmit = true
      
      if (this.editingProduct && this.editingProduct.id) {
        await this.productService.updateProduct(this.editingProduct.id, this.formData)
      } else {
        await this.productService.createProduct(this.formData)
      }

      this.showAddDialog = false
      this.showEditDialog = false
      this.resetForm()
      await this.loadData()
    } catch (error) {
      console.error('保存产品失败:', error)
    } finally {
      this.loadingSubmit = false
    }
  }

  /**
   * 删除产品
   */
  async deleteProduct(): Promise<void> {
    if (!this.deleteProductId) return

    try {
      await this.productService.deleteProduct(this.deleteProductId)
      this.showDeleteDialog = false
      this.deleteProductId = null
      await this.loadData()
    } catch (error) {
      console.error('删除产品失败:', error)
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
            .backgroundColor('#1976d2')
            .fontColor(Color.White)
            .borderRadius(8)
            .fontSize(14)
            .layoutWeight(1)
          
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
              // 汇总卡片
              if (this.summary) {
                Row({ space: 16 }) {
                  CardComponent({ title: '总产品数', description: this.summary.totalProducts.toString() })
                    .layoutWeight(1)
                  
                  CardComponent({ 
                    title: '总价值', 
                    description: FormatUtils.formatCurrency(this.summary.totalValue) 
                  })
                    .layoutWeight(1)
                  
                  CardComponent({ 
                    title: '低库存', 
                    description: this.summary.lowStockProducts.toString() 
                  })
                    .layoutWeight(1)
                  
                  CardComponent({ title: '缺货', description: this.summary.outOfStockProducts.toString() })
                    .layoutWeight(1)
                }
                .width('100%')
              }

              // 搜索和添加区域
              Row({ space: 12 }) {
                TextInput({ placeholder: '搜索产品...', text: this.searchTerm })
                  .layoutWeight(1)
                  .height(40)
                  .borderRadius(8)
                  .border({ width: 1, color: '#e0e0e0' })
                  .onChange((value: string) => {
                    this.searchTerm = value
                  })

                Button('搜索')
                  .height(40)
                  .backgroundColor('#1976d2')
                  .fontColor(Color.White)
                  .borderRadius(8)
                  .onClick(() => {
                    this.searchProducts()
                  })

                Button('添加产品')
                  .height(40)
                  .backgroundColor('#4caf50')
                  .fontColor(Color.White)
                  .borderRadius(8)
                  .onClick(() => {
                    this.showAddProductDialog()
                  })
              }
              .width('100%')

              // 产品列表
              CardComponent({ title: '产品列表' }) {
                if (this.products.length === 0) {
                  EmptyState({ 
                    text: '暂无产品数据',
                    actionText: '添加产品',
                    onAction: () => this.showAddProductDialog()
                  })
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('产品名称').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(2)
                      Text('价格').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('库存').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('状态').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('操作').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                    }
                    .width('100%')
                    .padding(8)
                    .backgroundColor('#f5f5f5')
                    .borderRadius(4)

                    // 产品行
                    ForEach(this.products, (product: Product) => {
                      Row() {
                        Column({ space: 4 }) {
                          Text(product.name)
                            .fontSize(14)
                            .fontWeight(FontWeight.Medium)
                          if (product.description) {
                            Text(product.description)
                              .fontSize(12)
                              .fontColor('#666666')
                          }
                        }
                        .alignItems(HorizontalAlign.Start)
                        .layoutWeight(2)

                        Text(FormatUtils.formatCurrency(product.price))
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(product.stockQuantity.toString())
                          .fontSize(14)
                          .layoutWeight(1)

                        StatusBadge({
                          status: product.stockQuantity === 0 ? '缺货' : 
                                  product.stockQuantity <= 10 ? '低库存' : '正常',
                          type: product.stockQuantity === 0 ? 'error' : 
                                product.stockQuantity <= 10 ? 'warning' : 'success'
                        })
                        .layoutWeight(1)

                        Row({ space: 8 }) {
                          Button('编辑')
                            .fontSize(12)
                            .height(28)
                            .backgroundColor('#2196f3')
                            .fontColor(Color.White)
                            .borderRadius(4)
                            .onClick(() => {
                              this.showEditProductDialog(product)
                            })

                          Button('删除')
                            .fontSize(12)
                            .height(28)
                            .backgroundColor('#f44336')
                            .fontColor(Color.White)
                            .borderRadius(4)
                            .onClick(() => {
                              if (product.id) {
                                this.showDeleteConfirmDialog(product.id)
                              }
                            })
                        }
                        .layoutWeight(1)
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
    .title('库存管理')
    .titleMode(NavigationTitleMode.Mini)
    .bindSheet($$this.showAddDialog, this.AddProductDialog(), {
      height: 400,
      dragBar: true
    })
    .bindSheet($$this.showEditDialog, this.EditProductDialog(), {
      height: 400,
      dragBar: true
    })
    .bindSheet($$this.showDeleteDialog, this.DeleteConfirmDialog(), {
      height: 200,
      dragBar: true
    })
  }

  /**
   * 添加产品对话框
   */
  @Builder AddProductDialog() {
    Column({ space: 16 }) {
      Text('添加产品')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      InputField({
        label: '产品名称',
        placeholder: '请输入产品名称',
        value: this.formData.name,
        required: true,
        error: this.formErrors.name,
        onValueChange: (value: string) => {
          this.formData.name = value
        }
      })

      InputField({
        label: '产品描述',
        placeholder: '请输入产品描述',
        value: this.formData.description || '',
        onValueChange: (value: string) => {
          this.formData.description = value
        }
      })

      NumberInputField({
        label: '价格',
        placeholder: '请输入价格',
        value: this.formData.price,
        required: true,
        error: this.formErrors.price,
        min: 0.01,
        onValueChange: (value: number) => {
          this.formData.price = value
        }
      })

      NumberInputField({
        label: '库存数量',
        placeholder: '请输入库存数量',
        value: this.formData.stockQuantity || 0,
        min: 0,
        onValueChange: (value: number) => {
          this.formData.stockQuantity = value
        }
      })

      Row({ space: 12 }) {
        SecondaryButton({
          text: '取消',
          onButtonClick: () => {
            this.showAddDialog = false
            this.resetForm()
          }
        })
        .layoutWeight(1)

        PrimaryButton({
          text: '保存',
          loading: this.loadingSubmit,
          onButtonClick: () => {
            this.submitForm()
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
   * 编辑产品对话框
   */
  @Builder EditProductDialog() {
    Column({ space: 16 }) {
      Text('编辑产品')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      InputField({
        label: '产品名称',
        placeholder: '请输入产品名称',
        value: this.formData.name,
        required: true,
        error: this.formErrors.name,
        onValueChange: (value: string) => {
          this.formData.name = value
        }
      })

      InputField({
        label: '产品描述',
        placeholder: '请输入产品描述',
        value: this.formData.description || '',
        onValueChange: (value: string) => {
          this.formData.description = value
        }
      })

      NumberInputField({
        label: '价格',
        placeholder: '请输入价格',
        value: this.formData.price,
        required: true,
        error: this.formErrors.price,
        min: 0.01,
        onValueChange: (value: number) => {
          this.formData.price = value
        }
      })

      NumberInputField({
        label: '库存数量',
        placeholder: '请输入库存数量',
        value: this.formData.stockQuantity || 0,
        min: 0,
        onValueChange: (value: number) => {
          this.formData.stockQuantity = value
        }
      })

      Row({ space: 12 }) {
        SecondaryButton({
          text: '取消',
          onButtonClick: () => {
            this.showEditDialog = false
            this.resetForm()
          }
        })
        .layoutWeight(1)

        PrimaryButton({
          text: '保存',
          loading: this.loadingSubmit,
          onButtonClick: () => {
            this.submitForm()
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
   * 删除确认对话框
   */
  @Builder DeleteConfirmDialog() {
    Column({ space: 16 }) {
      Text('确认删除')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')

      Text('确定要删除这个产品吗？此操作不可撤销。')
        .fontSize(14)
        .fontColor('#666666')
        .width('100%')

      Row({ space: 12 }) {
        SecondaryButton({
          text: '取消',
          onButtonClick: () => {
            this.showDeleteDialog = false
            this.deleteProductId = null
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
            this.deleteProduct()
          })
      }
      .width('100%')
    }
    .padding(16)
    .width('100%')
  }
}