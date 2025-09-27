import { AppConstants } from '../constants/AppConstants'

/**
 * 格式化工具类
 * 提供货币、日期、数字等格式化功能
 */
export class FormatUtils {
  
  /**
   * 格式化货币显示
   * @param value 数值
   * @returns 格式化后的货币字符串
   */
  static formatCurrency(value: number): string {
    try {
      return new Intl.NumberFormat(AppConstants.CURRENCY_CONFIG.LOCALE, {
        style: 'currency',
        currency: AppConstants.CURRENCY_CONFIG.CURRENCY,
        maximumFractionDigits: AppConstants.CURRENCY_CONFIG.MAX_FRACTION_DIGITS,
      }).format(value)
    } catch (error) {
      // 如果Intl不可用，使用简单格式化
      return `¥${value.toFixed(2)}`
    }
  }

  /**
   * 格式化日期显示
   * @param date 日期字符串或Date对象
   * @returns 格式化后的日期字符串
   */
  static formatDate(date: string | Date): string {
    try {
      const dateObj = typeof date === 'string' ? new Date(date) : date
      return dateObj.toLocaleDateString('zh-CN', {
        year: 'numeric',
        month: '2-digit',
        day: '2-digit'
      })
    } catch (error) {
      return date.toString()
    }
  }

  /**
   * 格式化日期时间显示
   * @param date 日期字符串或Date对象
   * @returns 格式化后的日期时间字符串
   */
  static formatDateTime(date: string | Date): string {
    try {
      const dateObj = typeof date === 'string' ? new Date(date) : date
      return dateObj.toLocaleString('zh-CN', {
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit'
      })
    } catch (error) {
      return date.toString()
    }
  }

  /**
   * 格式化数字显示（千分位分隔）
   * @param value 数值
   * @returns 格式化后的数字字符串
   */
  static formatNumber(value: number): string {
    try {
      return new Intl.NumberFormat('zh-CN').format(value)
    } catch (error) {
      return value.toString()
    }
  }

  /**
   * 获取当前日期时间字符串（用于数据库存储）
   * @returns ISO格式的日期时间字符串
   */
  static getCurrentDateTime(): string {
    return new Date().toISOString()
  }

  /**
   * 获取当前日期字符串（用于数据库存储）
   * @returns YYYY-MM-DD格式的日期字符串
   */
  static getCurrentDate(): string {
    const now = new Date()
    return now.getFullYear() + '-' + 
           String(now.getMonth() + 1).padStart(2, '0') + '-' + 
           String(now.getDate()).padStart(2, '0')
  }
}