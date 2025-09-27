import { router } from '@kit.ArkUI'

/**
 * 路由管理器
 * 负责应用内页面导航和路由管理
 */
export class RouterManager {
  
  /**
   * 导航到库存管理页面
   */
  static navigateToInventory() {
    router.pushUrl({
      url: 'pages/Index'
    }).catch((error: Error) => {
      console.error('导航到库存页面失败:', error)
    })
  }

  /**
   * 导航到采购管理页面
   */
  static navigateToPurchase() {
    router.pushUrl({
      url: 'pages/PurchasePage'
    }).catch((error: Error) => {
      console.error('导航到采购页面失败:', error)
    })
  }

  /**
   * 导航到销售管理页面
   */
  static navigateToSales() {
    router.pushUrl({
      url: 'pages/SalesPage'
    }).catch((error: Error) => {
      console.error('导航到销售页面失败:', error)
    })
  }

  /**
   * 导航到报表分析页面
   */
  static navigateToReports() {
    router.pushUrl({
      url: 'pages/ReportsPage'
    }).catch((error: Error) => {
      console.error('导航到报表页面失败:', error)
    })
  }

  /**
   * 返回上一页
   */
  static goBack() {
    router.back()
  }

  /**
   * 替换当前页面
   * @param url 目标页面URL
   * @param params 传递的参数
   */
  static replaceUrl(url: string, params?: Record<string, Object>) {
    router.replaceUrl({
      url: url,
      params: params
    }).catch((error: Error) => {
      console.error('替换页面失败:', error)
    })
  }

  /**
   * 清空路由栈并导航到指定页面
   * @param url 目标页面URL
   * @param params 传递的参数
   */
  static clearAndNavigate(url: string, params?: Record<string, Object>) {
    router.clear()
    router.pushUrl({
      url: url,
      params: params
    }).catch((error: Error) => {
      console.error('清空并导航失败:', error)
    })
  }

  /**
   * 获取当前页面路由信息
   */
  static getCurrentRouterInfo() {
    return router.getState()
  }
}