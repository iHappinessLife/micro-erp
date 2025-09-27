"use client"

import { useState, useEffect } from "react"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table"
import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import { Skeleton } from "@/components/ui/skeleton"
import { ChartContainer, ChartTooltip, ChartTooltipContent } from "@/components/ui/chart"
import { LineChart, Line, BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts'
import { Calendar } from "@/components/ui/calendar"
import { DateRange } from 'react-day-picker'
import { DateRangePicker } from '@/components/ui/date-range-picker' // Assume or create
import { format } from "date-fns"
import { Loader2 } from "lucide-react"
import { Package, TrendingUp, Activity, BarChart3 } from "lucide-react"

type ChartConfig = {
  [key: string]: {
    label: string
    color: string
  }
}

export default function ReportsPage() {
  const [inventorySummary, setInventorySummary] = useState<any>(null)
  const [salesSummary, setSalesSummary] = useState<any>(null)
  const [profitLoss, setProfitLoss] = useState<any>(null)
  const [loading, setLoading] = useState(true)
  const [dateRange, setDateRange] = useState<DateRange>({ from: new Date(new Date().setDate(new Date().getDate() - 30)), to: new Date() })

  // 统一人民币格式
  const formatCurrency = (value: number) =>
    new Intl.NumberFormat("zh-CN", {
      style: "currency",
      currency: "CNY",
      maximumFractionDigits: 2,
    }).format(value)

  useEffect(() => {
    fetchReports()
  }, [dateRange])

  const fetchReports = async () => {
    setLoading(true)
    const startDate = format(dateRange.from!, "yyyy-MM-dd")
    const endDate = format(dateRange.to!, "yyyy-MM-dd")
    const [invRes, salesRes, profitRes] = await Promise.all([
      fetch("/api/reports/inventory-summary"),
      fetch(`/api/reports/sales-summary?startDate=${startDate}&endDate=${endDate}&groupBy=monthly`),
      fetch(`/api/reports/profit-loss?startDate=${startDate}&endDate=${endDate}&detailed=true`),
    ])
    if (invRes.ok) setInventorySummary(await invRes.json())
    if (salesRes.ok) setSalesSummary(await salesRes.json())
    if (profitRes.ok) setProfitLoss(await profitRes.json())
    setLoading(false)
  }

  if (loading) {
    return (
      <div className="container mx-auto py-10">
        <Skeleton className="h-64 w-full" />
      </div>
    )
  }

  const chartConfig: ChartConfig = {
    revenue: { label: "收入", color: "hsl(var(--chart-1))" },
    cost: { label: "成本", color: "hsl(var(--chart-2))" },
    profit: { label: "利润", color: "hsl(var(--chart-3))" },
    orders: { label: "订单数", color: "hsl(var(--chart-4))" },
  }

  const salesData = salesSummary?.groupedData?.map((item: any) => ({
    month: item.month,
    orders: item.totalOrders,
    amount: item.totalAmount,
  })) || []

  return (
    <div className="container mx-auto py-10 max-w-7xl space-y-6">
      <div className="flex justify-between items-center">
        <h1 className="text-3xl font-bold flex items-center gap-2">
          <BarChart3 className="h-8 w-8" />
          报表分析
        </h1>
        {/* Date Range Picker */}
        <DateRangePicker date={dateRange} onDateChange={setDateRange} />
      </div>

      {/* Inventory Summary */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Package className="h-5 w-5" />
            <CardTitle>库存摘要</CardTitle>
          </div>
          <CardDescription>低库存产品和总价值</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="grid md:grid-cols-4 gap-4 mb-6">
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold">{inventorySummary?.summary?.totalProducts}</div>
                <p className="text-muted-foreground">总产品</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold text-destructive">{inventorySummary?.summary?.lowStockCount}</div>
                <p className="text-muted-foreground">低库存</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold">{inventorySummary?.summary?.totalValue != null ? formatCurrency(inventorySummary.summary.totalValue) : "--"}</div>
                <p className="text-muted-foreground">低库存价值</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold">{inventorySummary?.summary?.threshold}</div>
                <p className="text-muted-foreground">阈值</p>
              </CardContent>
            </Card>
          </div>
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>产品</TableHead>
                <TableHead>库存</TableHead>
                <TableHead>价格 (¥)</TableHead>
                <TableHead>价值 (¥)</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {inventorySummary?.products?.map((product: any) => (
                <TableRow key={product.id} className="hover:bg-accent/40">
                  <TableCell>{product.name}</TableCell>
                  <TableCell className="font-medium">{product.stockQuantity}</TableCell>
                  <TableCell>{product.price != null ? formatCurrency(product.price) : "--"}</TableCell>
                  <TableCell>{product.value != null ? formatCurrency(product.value) : "--"}</TableCell>
                </TableRow>
              )) || <TableRow><TableCell colSpan={4} className="text-center">无低库存产品</TableCell></TableRow>}
            </TableBody>
          </Table>
        </CardContent>
      </Card>

      {/* Sales Summary */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <TrendingUp className="h-5 w-5" />
            <CardTitle>销售摘要</CardTitle>
          </div>
          <CardDescription>销售趋势和订单统计</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="grid md:grid-cols-3 gap-4 mb-6">
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold">{salesSummary?.summary?.totalOrders}</div>
                <p className="text-muted-foreground">总订单</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold">{salesSummary?.summary?.totalAmount != null ? formatCurrency(salesSummary.summary.totalAmount) : "--"}</div>
                <p className="text-muted-foreground">总金额</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold">{salesSummary?.summary?.avgOrderValue != null ? formatCurrency(salesSummary.summary.avgOrderValue) : "--"}</div>
                <p className="text-muted-foreground">平均订单价值</p>
              </CardContent>
            </Card>
          </div>
          <ChartContainer config={chartConfig} className="aspect-auto h-[250px] w-full">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={salesData}>
                <CartesianGrid vertical={false} />
                <XAxis dataKey="month" tickLine={false} axisLine={false} tickMargin={8} />
                <YAxis />
                <Tooltip content={<ChartTooltipContent indicator="dot" />} />
                <Line dataKey="amount" stroke="var(--color-revenue)" strokeWidth={2} />
                <Line dataKey="orders" stroke="var(--color-orders)" strokeWidth={2} strokeDasharray="3 3" />
              </LineChart>
            </ResponsiveContainer>
          </ChartContainer>
        </CardContent>
      </Card>

      {/* Profit/Loss */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Activity className="h-5 w-5" />
            <CardTitle>利润损失分析</CardTitle>
          </div>
          <CardDescription>收入、成本和利润比较</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="grid md:grid-cols-4 gap-4 mb-6">
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold text-green-600">{profitLoss?.totalRevenue != null ? formatCurrency(profitLoss.totalRevenue) : "--"}</div>
                <p className="text-muted-foreground">总收入</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className="text-2xl font-bold text-red-600">{profitLoss?.totalCosts != null ? formatCurrency(profitLoss.totalCosts) : "--"}</div>
                <p className="text-muted-foreground">总成本</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className={`text-2xl font-bold ${profitLoss?.grossProfit > 0 ? 'text-green-600' : 'text-red-600'}`}>{profitLoss?.grossProfit != null ? formatCurrency(profitLoss.grossProfit) : "--"}</div>
                <p className="text-muted-foreground">毛利润</p>
              </CardContent>
            </Card>
            <Card className="transition-shadow hover:shadow-md">
              <CardContent className="p-6">
                <div className={`text-2xl font-bold ${profitLoss?.profitMargin > 0 ? 'text-green-600' : 'text-red-600'}`}>{profitLoss?.profitMargin?.toFixed(2)}%</div>
                <p className="text-muted-foreground">利润率</p>
              </CardContent>
            </Card>
          </div>
          <ChartContainer config={chartConfig} className="aspect-auto h-[300px] w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={[{ name: '收入', revenue: profitLoss?.totalRevenue }, { name: '成本', cost: profitLoss?.totalCosts }, { name: '利润', profit: profitLoss?.grossProfit }]} >
                <CartesianGrid vertical={false} />
                <XAxis dataKey="name" tickLine={false} axisLine={false} tickMargin={8} />
                <YAxis />
                <Tooltip content={<ChartTooltipContent />} />
                <Bar dataKey="revenue" fill="var(--color-revenue)" />
                <Bar dataKey="cost" fill="var(--color-cost)" />
                <Bar dataKey="profit" fill="var(--color-profit)" />
              </BarChart>
            </ResponsiveContainer>
          </ChartContainer>
          {profitLoss?.productProfitability && (
            <div className="mt-6">
              <h3 className="text-lg font-semibold mb-2">产品利润分析</h3>
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>产品</TableHead>
                    <TableHead>收入 (¥)</TableHead>
                    <TableHead>成本 (¥)</TableHead>
                    <TableHead>利润 (¥)</TableHead>
                    <TableHead>利润率</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {profitLoss.productProfitability.slice(0, 10).map((prod: any) => (
                    <TableRow key={prod.productId} className="hover:bg-accent/40">
                      <TableCell>{prod.productName}</TableCell>
                      <TableCell>{formatCurrency(prod.totalRevenue)}</TableCell>
                      <TableCell>{formatCurrency(prod.totalCost)}</TableCell>
                      <TableCell>{formatCurrency(prod.grossProfit)}</TableCell>
                      <TableCell>{prod.profitMargin.toFixed(2)}%</TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  )
}