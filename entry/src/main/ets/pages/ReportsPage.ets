import { ReportService } from '../service/ReportService'
import { RouterManager } from '../common/router/RouterManager'
import { 
  InventorySummary, 
  SalesSummary, 
  ProfitLoss, 
  TopSellingProduct, 
  TopCustomer, 
  LowStockProduct,
  DateRange
} from '../model/DataModels'
import { FormatUtils } from '../common/utils/FormatUtils'
import { 
  CardComponent, 
  LoadingIndicator, 
  EmptyState 
} from '../components/CommonComponents'

/**
 * 报表分析页面
 * 对应Web版本的报表统计功能
 */
@Entry
@Component
struct ReportsPage {
  @State inventorySummary: InventorySummary | null = null
  @State salesSummary: SalesSummary[] = []
  @State profitLoss: ProfitLoss[] = []
  @State topProducts: TopSellingProduct[] = []
  @State topCustomers: TopCustomer[] = []
  @State lowStockProducts: LowStockProduct[] = []
  @State loading: boolean = true
  @State dateRange: DateRange = {
    startDate: '',
    endDate: ''
  }

  private reportService = new ReportService()

  aboutToAppear(): void {
    this.initDateRange()
    this.loadData()
  }

  /**
   * 初始化日期范围（最近30天）
   */
  initDateRange(): void {
    const endDate = new Date()
    const startDate = new Date()
    startDate.setDate(endDate.getDate() - 30)
    
    this.dateRange = {
      startDate: FormatUtils.getCurrentDate(),
      endDate: FormatUtils.getCurrentDate()
    }
    
    // 设置为30天前
    this.dateRange.startDate = startDate.getFullYear() + '-' + 
                               String(startDate.getMonth() + 1).padStart(2, '0') + '-' + 
                               String(startDate.getDate()).padStart(2, '0')
  }

  /**
   * 加载报表数据
   */
  async loadData(): Promise<void> {
    try {
      this.loading = true
      
      const results = await Promise.all([
        this.reportService.getInventorySummary(),
        this.reportService.getSalesSummary(this.dateRange.startDate, this.dateRange.endDate, 'monthly'),
        this.reportService.getProfitLoss(this.dateRange.startDate, this.dateRange.endDate, 'monthly'),
        this.reportService.getTopSellingProducts(this.dateRange.startDate, this.dateRange.endDate, 5),
        this.reportService.getTopCustomers(this.dateRange.startDate, this.dateRange.endDate, 5),
        this.reportService.getLowStockProducts(10)
      ])

      this.inventorySummary = results[0]
      this.salesSummary = results[1]
      this.profitLoss = results[2]
      this.topProducts = results[3]
      this.topCustomers = results[4]
      this.lowStockProducts = results[5]
    } catch (error) {
      console.error('加载报表数据失败:', error)
    } finally {
      this.loading = false
    }
  }

  /**
   * 刷新数据
   */
  async refreshData(): Promise<void> {
    await this.loadData()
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
            .backgroundColor('#1976d2')
            .fontColor(Color.White)
            .borderRadius(8)
            .fontSize(14)
            .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })

        if (this.loading) {
          LoadingIndicator({ text: '加载报表数据中...' })
        } else {
          Scroll() {
            Column({ space: 16 }) {
              // 日期范围选择
              Row({ space: 12 }) {
                Text('报表日期范围:')
                  .fontSize(14)
                  .fontColor('#333333')

                Text(`${this.dateRange.startDate} 至 ${this.dateRange.endDate}`)
                  .fontSize(14)
                  .fontColor('#666666')

                Blank()

                Button('刷新')
                  .height(32)
                  .backgroundColor('#1976d2')
                  .fontColor(Color.White)
                  .borderRadius(6)
                  .fontSize(12)
                  .onClick(() => {
                    this.refreshData()
                  })
              }
              .width('100%')

              // 库存汇总
              if (this.inventorySummary) {
                CardComponent({ title: '库存汇总' }) {
                  Row({ space: 16 }) {
                    Column({ space: 4 }) {
                      Text(this.inventorySummary.totalProducts.toString())
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#1976d2')
                      Text('总产品数')
                        .fontSize(12)
                        .fontColor('#666666')
                    }
                    .layoutWeight(1)

                    Column({ space: 4 }) {
                      Text(FormatUtils.formatCurrency(this.inventorySummary.totalValue))
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#4caf50')
                      Text('总价值')
                        .fontSize(12)
                        .fontColor('#666666')
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Center)

                    Column({ space: 4 }) {
                      Text(this.inventorySummary.lowStockProducts.toString())
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#ff9800')
                      Text('低库存')
                        .fontSize(12)
                        .fontColor('#666666')
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Center)

                    Column({ space: 4 }) {
                      Text(this.inventorySummary.outOfStockProducts.toString())
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#f44336')
                      Text('缺货')
                        .fontSize(12)
                        .fontColor('#666666')
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Center)
                  }
                  .width('100%')
                }
              }

              // 销售汇总
              CardComponent({ title: '销售汇总' }) {
                if (this.salesSummary.length === 0) {
                  EmptyState({ text: '暂无销售数据' })
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('期间').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('订单数').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('销售额').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('平均订单').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                    }
                    .width('100%')
                    .padding(8)
                    .backgroundColor('#f5f5f5')
                    .borderRadius(4)

                    // 数据行
                    ForEach(this.salesSummary, (summary: SalesSummary) => {
                      Row() {
                        Text(summary.period)
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(summary.totalOrders.toString())
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(summary.totalSales))
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(summary.averageOrderValue))
                          .fontSize(14)
                          .layoutWeight(1)
                      }
                      .width('100%')
                      .padding(8)
                      .border({ width: { bottom: 1 }, color: '#e0e0e0' })
                    })
                  }
                }
              }

              // 损益分析
              CardComponent({ title: '损益分析' }) {
                if (this.profitLoss.length === 0) {
                  EmptyState({ text: '暂无损益数据' })
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('期间').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('收入').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('成本').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('利润').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('利润率').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                    }
                    .width('100%')
                    .padding(8)
                    .backgroundColor('#f5f5f5')
                    .borderRadius(4)

                    // 数据行
                    ForEach(this.profitLoss, (profit: ProfitLoss) => {
                      Row() {
                        Text(profit.period)
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(profit.revenue))
                          .fontSize(14)
                          .fontColor('#4caf50')
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(profit.cost))
                          .fontSize(14)
                          .fontColor('#f44336')
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(profit.profit))
                          .fontSize(14)
                          .fontColor(profit.profit >= 0 ? '#4caf50' : '#f44336')
                          .layoutWeight(1)

                        Text(`${profit.margin.toFixed(1)}%`)
                          .fontSize(14)
                          .fontColor(profit.margin >= 0 ? '#4caf50' : '#f44336')
                          .layoutWeight(1)
                      }
                      .width('100%')
                      .padding(8)
                      .border({ width: { bottom: 1 }, color: '#e0e0e0' })
                    })
                  }
                }
              }

              // 热销产品
              CardComponent({ title: '热销产品 TOP 5' }) {
                if (this.topProducts.length === 0) {
                  EmptyState({ text: '暂无销售数据' })
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('产品名称').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(2)
                      Text('销售数量').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('销售收入').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                    }
                    .width('100%')
                    .padding(8)
                    .backgroundColor('#f5f5f5')
                    .borderRadius(4)

                    // 数据行
                    ForEach(this.topProducts, (product: TopSellingProduct, index: number) => {
                      Row() {
                        Row({ space: 8 }) {
                          Text(`${index + 1}`)
                            .fontSize(12)
                            .fontColor('#1976d2')
                            .width(20)
                          Text(product.productName)
                            .fontSize(14)
                        }
                        .layoutWeight(2)

                        Text(product.totalQuantity.toString())
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(product.totalRevenue))
                          .fontSize(14)
                          .layoutWeight(1)
                      }
                      .width('100%')
                      .padding(8)
                      .border({ width: { bottom: 1 }, color: '#e0e0e0' })
                    })
                  }
                }
              }

              // 优质客户
              CardComponent({ title: '优质客户 TOP 5' }) {
                if (this.topCustomers.length === 0) {
                  EmptyState({ text: '暂无客户数据' })
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('客户名称').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(2)
                      Text('订单数').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('消费金额').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                    }
                    .width('100%')
                    .padding(8)
                    .backgroundColor('#f5f5f5')
                    .borderRadius(4)

                    // 数据行
                    ForEach(this.topCustomers, (customer: TopCustomer, index: number) => {
                      Row() {
                        Row({ space: 8 }) {
                          Text(`${index + 1}`)
                            .fontSize(12)
                            .fontColor('#1976d2')
                            .width(20)
                          Text(customer.customerName)
                            .fontSize(14)
                        }
                        .layoutWeight(2)

                        Text(customer.totalOrders.toString())
                          .fontSize(14)
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(customer.totalRevenue))
                          .fontSize(14)
                          .layoutWeight(1)
                      }
                      .width('100%')
                      .padding(8)
                      .border({ width: { bottom: 1 }, color: '#e0e0e0' })
                    })
                  }
                }
              }

              // 库存预警
              CardComponent({ title: '库存预警' }) {
                if (this.lowStockProducts.length === 0) {
                  Column({ space: 16 }) {
                    Text('✓')
                      .fontSize(48)
                      .fontColor('#4caf50')
                      .fontWeight(FontWeight.Bold)

                    Text('库存充足，无需预警')
                      .fontSize(16)
                      .fontColor('#4caf50')
                  }
                  .width('100%')
                  .height(120)
                  .justifyContent(FlexAlign.Center)
                  .alignItems(HorizontalAlign.Center)
                } else {
                  Column({ space: 8 }) {
                    // 表头
                    Row() {
                      Text('产品名称').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(2)
                      Text('当前库存').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                      Text('库存价值').fontSize(14).fontWeight(FontWeight.Bold).layoutWeight(1)
                    }
                    .width('100%')
                    .padding(8)
                    .backgroundColor('#fff3e0')
                    .borderRadius(4)

                    // 数据行
                    ForEach(this.lowStockProducts, (product: LowStockProduct) => {
                      Row() {
                        Text(product.productName)
                          .fontSize(14)
                          .layoutWeight(2)

                        Text(product.currentStock.toString())
                          .fontSize(14)
                          .fontColor(product.currentStock === 0 ? '#f44336' : '#ff9800')
                          .layoutWeight(1)

                        Text(FormatUtils.formatCurrency(product.stockValue))
                          .fontSize(14)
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
    .title('报表分析')
    .titleMode(NavigationTitleMode.Mini)
  }
}