/**
 * 应用自定义错误类
 * 符合ArkTS的throw语句要求
 */
export class AppError extends Error {
  public code: string
  public details?: string

  constructor(message: string, code: string = 'UNKNOWN_ERROR', details?: string) {
    super(message)
    this.name = 'AppError'
    this.code = code
    this.details = details
  }
}

/**
 * 数据库错误类
 */
export class DatabaseError extends AppError {
  constructor(message: string, details?: string) {
    super(message, 'DATABASE_ERROR', details)
    this.name = 'DatabaseError'
  }
}

/**
 * 业务逻辑错误类
 */
export class BusinessError extends AppError {
  constructor(message: string, details?: string) {
    super(message, 'BUSINESS_ERROR', details)
    this.name = 'BusinessError'
  }
}

/**
 * 验证错误类
 */
export class ValidationError extends AppError {
  constructor(message: string, details?: string) {
    super(message, 'VALIDATION_ERROR', details)
    this.name = 'ValidationError'
  }
}