import { RouterManager } from '../common/router/RouterManager'

/**
 * 导航栏组件
 * 提供统一的顶部导航栏，包含应用标题和页面切换按钮
 */
@Component
export struct NavigationBar {
  @Prop currentPage: 'inventory' | 'purchase' | 'sales' | 'reports' = 'inventory'

  /**
   * 获取按钮样式
   * @param isActive 是否为当前激活页面
   */
  private getButtonStyle(isActive: boolean) {
    return {
      backgroundColor: isActive ? '#1976d2' : Color.Transparent,
      fontColor: isActive ? Color.White : '#666666',
      border: isActive ? undefined : { width: 1, color: '#e0e0e0' }
    }
  }

  build() {
    Row() {
      Text('鸿蒙Next 进销存系统')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
      
      Blank()
      
      Row({ space: 16 }) {
        Button('库存')
          .backgroundColor(this.getButtonStyle(this.currentPage === 'inventory').backgroundColor)
          .fontColor(this.getButtonStyle(this.currentPage === 'inventory').fontColor)
          .borderRadius(8)
          .fontSize(14)
          .border(this.getButtonStyle(this.currentPage === 'inventory').border)
          .onClick(() => {
            if (this.currentPage !== 'inventory') {
              RouterManager.navigateToInventory()
            }
          })
        
        Button('采购')
          .backgroundColor(this.getButtonStyle(this.currentPage === 'purchase').backgroundColor)
          .fontColor(this.getButtonStyle(this.currentPage === 'purchase').fontColor)
          .borderRadius(8)
          .fontSize(14)
          .border(this.getButtonStyle(this.currentPage === 'purchase').border)
          .onClick(() => {
            if (this.currentPage !== 'purchase') {
              RouterManager.navigateToPurchase()
            }
          })
        
        Button('销售')
          .backgroundColor(this.getButtonStyle(this.currentPage === 'sales').backgroundColor)
          .fontColor(this.getButtonStyle(this.currentPage === 'sales').fontColor)
          .borderRadius(8)
          .fontSize(14)
          .border(this.getButtonStyle(this.currentPage === 'sales').border)
          .onClick(() => {
            if (this.currentPage !== 'sales') {
              RouterManager.navigateToSales()
            }
          })
        
        Button('报表')
          .backgroundColor(this.getButtonStyle(this.currentPage === 'reports').backgroundColor)
          .fontColor(this.getButtonStyle(this.currentPage === 'reports').fontColor)
          .borderRadius(8)
          .fontSize(14)
          .border(this.getButtonStyle(this.currentPage === 'reports').border)
          .onClick(() => {
            if (this.currentPage !== 'reports') {
              RouterManager.navigateToReports()
            }
          })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 8 })
  }
}