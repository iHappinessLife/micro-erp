/**
 * 通用UI组件库
 * 提供应用中常用的UI组件，保持与Web版本的视觉一致性
 */

/**
 * 主要按钮组件
 */
@Component
export struct PrimaryButton {
  @Prop text: string = ''
  @Prop buttonEnabled: boolean = true
  @Prop loading: boolean = false
  onButtonClick?: () => void

  build() {
    Button(this.text) {
      if (this.loading) {
        LoadingProgress()
          .width(16)
          .height(16)
          .color(Color.White)
      }
    }
    .width('100%')
    .height(40)
    .backgroundColor(this.buttonEnabled ? '#1976d2' : '#cccccc')
    .fontColor(Color.White)
    .fontSize(16)
    .borderRadius(8)
    .enabled(this.buttonEnabled && !this.loading)
    .onClick(() => {
      if (this.onButtonClick && this.buttonEnabled && !this.loading) {
        this.onButtonClick()
      }
    })
  }
}

/**
 * 次要按钮组件
 */
@Component
export struct SecondaryButton {
  @Prop text: string = ''
  @Prop buttonEnabled: boolean = true
  onButtonClick?: () => void

  build() {
    Button(this.text)
      .width('100%')
      .height(40)
      .backgroundColor(Color.Transparent)
      .fontColor('#1976d2')
      .fontSize(16)
      .borderRadius(8)
      .border({ width: 1, color: '#1976d2' })
      .enabled(this.buttonEnabled)
      .onClick(() => {
        if (this.onButtonClick && this.buttonEnabled) {
          this.onButtonClick()
        }
      })
  }
}

/**
 * 卡片组件
 */
@Component
export struct CardComponent {
  @Prop title: string = ''
  @Prop description: string = ''
  @BuilderParam content?: () => void

  build() {
    Column() {
      if (this.title) {
        Row() {
          Text(this.title)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
          
          Blank()
        }
        .width('100%')
        .padding({ bottom: 8 })
      }

      if (this.description) {
        Text(this.description)
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 16 })
      }

      if (this.content) {
        this.content()
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({
      radius: 8,
      color: '#00000010',
      offsetX: 0,
      offsetY: 2
    })
  }
}

/**
 * 输入框组件
 */
@Component
export struct InputField {
  @Prop label: string = ''
  @Prop placeholder: string = ''
  @Prop value: string = ''
  @Prop required: boolean = false
  @Prop error: string = ''
  @Prop inputType: InputType = InputType.Normal
  onValueChange?: (value: string) => void

  build() {
    Column({ space: 4 }) {
      if (this.label) {
        Row() {
          Text(this.label)
            .fontSize(14)
            .fontColor('#333333')
            .fontWeight(FontWeight.Medium)
          
          if (this.required) {
            Text('*')
              .fontSize(14)
              .fontColor('#ff4444')
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }

      TextInput({ 
        placeholder: this.placeholder,
        text: this.value 
      })
        .width('100%')
        .height(40)
        .fontSize(16)
        .borderRadius(8)
        .border({ 
          width: 1, 
          color: this.error ? '#ff4444' : '#e0e0e0' 
        })
        .backgroundColor(Color.White)
        .type(this.inputType)
        .onChange((value: string) => {
          if (this.onValueChange) {
            this.onValueChange(value)
          }
        })

      if (this.error) {
        Text(this.error)
          .fontSize(12)
          .fontColor('#ff4444')
          .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 数字输入框组件
 */
@Component
export struct NumberInputField {
  @Prop label: string = ''
  @Prop placeholder: string = ''
  @Prop value: number = 0
  @Prop required: boolean = false
  @Prop error: string = ''
  @Prop min: number = 0
  @Prop max: number = Number.MAX_VALUE
  onValueChange?: (value: number) => void

  build() {
    Column({ space: 4 }) {
      if (this.label) {
        Row() {
          Text(this.label)
            .fontSize(14)
            .fontColor('#333333')
            .fontWeight(FontWeight.Medium)
          
          if (this.required) {
            Text('*')
              .fontSize(14)
              .fontColor('#ff4444')
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }

      TextInput({ 
        placeholder: this.placeholder,
        text: this.value.toString()
      })
        .width('100%')
        .height(40)
        .fontSize(16)
        .borderRadius(8)
        .border({ 
          width: 1, 
          color: this.error ? '#ff4444' : '#e0e0e0' 
        })
        .backgroundColor(Color.White)
        .type(InputType.Number)
        .onChange((value: string) => {
          if (this.onValueChange) {
            const numValue = parseFloat(value) || 0
            if (this.min !== undefined && numValue < this.min) return
            if (this.max !== undefined && numValue > this.max) return
            this.onValueChange(numValue)
          }
        })

      if (this.error) {
        Text(this.error)
          .fontSize(12)
          .fontColor('#ff4444')
          .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 状态标签组件
 */
@Component
export struct StatusBadge {
  @Prop status: string = ''
  @Prop type: 'success' | 'warning' | 'error' | 'info' = 'info'

  private getStatusColor(): string {
    switch (this.type) {
      case 'success':
        return '#4caf50'
      case 'warning':
        return '#ff9800'
      case 'error':
        return '#f44336'
      default:
        return '#2196f3'
    }
  }

  private getStatusBgColor(): string {
    switch (this.type) {
      case 'success':
        return '#e8f5e8'
      case 'warning':
        return '#fff3e0'
      case 'error':
        return '#ffebee'
      default:
        return '#e3f2fd'
    }
  }

  build() {
    Text(this.status)
      .fontSize(12)
      .fontColor(this.getStatusColor())
      .backgroundColor(this.getStatusBgColor())
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .borderRadius(12)
  }
}

/**
 * 加载指示器组件
 */
@Component
export struct LoadingIndicator {
  @Prop text: string = '加载中...'

  build() {
    Column({ space: 16 }) {
      Text('📋')
        .fontSize(48)
        .opacity(0.5)

      LoadingProgress()
        .width(32)
        .height(32)
        .color('#1976d2')

      Text(this.text)
        .fontSize(14)
        .fontColor('#666666')
    }
    .width('100%')
    .height(120)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}

/**
 * 空状态组件
 */
@Component
export struct EmptyState {
  @Prop text: string = '暂无数据'
  @Prop actionText: string = ''
  onAction?: () => void

  build() {
    Column({ space: 16 }) {
      Text('📋')
        .fontSize(48)
        .opacity(0.5)

      Text(this.text)
        .fontSize(16)
        .fontColor('#999999')

      if (this.actionText && this.onAction) {
        Button(this.actionText)
          .backgroundColor('#1976d2')
          .fontColor(Color.White)
          .borderRadius(8)
          .onClick(() => {
            if (this.onAction) {
              this.onAction()
            }
          })
      }
    }
    .width('100%')
    .height(200)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}