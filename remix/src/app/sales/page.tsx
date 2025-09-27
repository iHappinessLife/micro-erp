"use client"

import { useState, useEffect } from "react"
import { Button } from "@/components/ui/button"
import { Input } from "@/components/ui/input"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table"
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from "@/components/ui/dialog"
import { Label } from "@/components/ui/label"
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select"
import { Calendar } from "@/components/ui/calendar"
import { format } from "date-fns"
import { CalendarIcon, Plus, Trash2, Loader2, FileText, Edit } from "lucide-react"
import { useForm, useFieldArray } from "react-hook-form"
import { zodResolver } from "@hookform/resolvers/zod"
import * as z from "zod"
import { Form, FormControl, FormField, FormItem, FormLabel, FormMessage } from "@/components/ui/form"
import { Badge } from "@/components/ui/badge"
import { AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle as AlertTitle, AlertDialogTrigger } from "@/components/ui/alert-dialog"
import { Skeleton } from "@/components/ui/skeleton"
import { Popover, PopoverContent, PopoverTrigger } from "@/components/ui/popover"
import { cn } from "@/lib/utils"

const salesOrderSchema = z.object({
  customerId: z.number().min(1),
  orderDate: z.date(),
  status: z.enum(["pending", "shipped", "delivered", "cancelled"]).optional(),
  items: z.array(z.object({
    productId: z.number().min(1),
    quantity: z.number().min(1),
    unitPrice: z.number().min(0.01),
  })).min(1),
})

type SalesOrderData = z.infer<typeof salesOrderSchema>

const customerSchema = z.object({
  name: z.string().min(1, "名称不能为空"),
  contact: z.string().optional(),
})

type CustomerData = z.infer<typeof customerSchema>

export default function SalesPage() {
  const [salesOrders, setSalesOrders] = useState([])
  const [customers, setCustomers] = useState([])
  const [products, setProducts] = useState([])
  const [loading, setLoading] = useState(true)
  const [open, setOpen] = useState(false)
  const [invoiceOpen, setInvoiceOpen] = useState(false)
  const [selectedOrder, setSelectedOrder] = useState<any>(null)
  const [loadingSubmit, setLoadingSubmit] = useState(false)
  const [orderDatePopover, setOrderDatePopover] = useState(false)
  const [deleteId, setDeleteId] = useState<number | null>(null)
  const [customerDialogOpen, setCustomerDialogOpen] = useState(false)
  const [editCustomerId, setEditCustomerId] = useState<number | null>(null)
  const [deleteCustomerId, setDeleteCustomerId] = useState<number | null>(null)
  const [customerLoading, setCustomerLoading] = useState(false)
  const [isEditing, setIsEditing] = useState(false)

  // 统一人民币格式
  const formatCurrency = (value: number) =>
    new Intl.NumberFormat("zh-CN", {
      style: "currency",
      currency: "CNY",
      maximumFractionDigits: 2,
    }).format(value)

  const customerForm = useForm<CustomerData>({
    resolver: zodResolver(customerSchema),
    defaultValues: {
      name: "",
      contact: "",
    },
  })

  const handleOpenCustomerDialog = () => {
    setEditCustomerId(null)
    customerForm.reset()
    setCustomerDialogOpen(true)
  }

  const handleEditCustomer = (customer: any) => {
    setEditCustomerId(customer.id)
    customerForm.setValue("name", customer.name)
    customerForm.setValue("contact", customer.contact || "")
    setCustomerDialogOpen(true)
  }

  const onCustomerSubmit = async (data: CustomerData) => {
    setCustomerLoading(true)
    try {
      let res
      if (editCustomerId) {
        res = await fetch(`/api/customers?id=${editCustomerId}`, {
          method: "PUT",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(data),
        })
      } else {
        res = await fetch("/api/customers", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(data),
        })
      }
      if (res.ok) {
        customerForm.reset()
        setCustomerDialogOpen(false)
        setEditCustomerId(null)
        fetchData()
      }
    } catch (error) {
      console.error(error)
    }
    setCustomerLoading(false)
  }

  const handleDeleteCustomer = async (id: number) => {
    const res = await fetch(`/api/customers?id=${id}`, { method: "DELETE" })
    if (res.ok) {
      fetchData()
      setDeleteCustomerId(null)
    }
  }

  const form = useForm<SalesOrderData>({
    resolver: zodResolver(salesOrderSchema),
    defaultValues: {
      customerId: 0,
      orderDate: new Date(),
      status: "pending",
      items: [{ productId: 0, quantity: 1, unitPrice: 0 }],
    },
  })

  const { fields, append, remove } = useFieldArray({
    control: form.control,
    name: "items",
  })

  useEffect(() => {
    fetchData()
  }, [])

  const fetchData = async () => {
    setLoading(true)
    const [ordersRes, customersRes, productsRes] = await Promise.all([
      fetch("/api/sales-orders"),
      fetch("/api/customers"),
      fetch("/api/products"),
    ])
    if (ordersRes.ok) setSalesOrders(await ordersRes.json())
    if (customersRes.ok) setCustomers(await customersRes.json())
    if (productsRes.ok) setProducts(await productsRes.json())
    setLoading(false)
  }

  const handleEdit = async (order: any) => {
    setSelectedOrder(order)
    try {
      const itemsRes = await fetch(`/api/sales-order-items?salesOrderId=${order.id}`)
      let items = []
      if (itemsRes.ok) {
        items = await itemsRes.json()
      }
      form.reset({
        customerId: order.customer.id,
        orderDate: new Date(order.orderDate),
        status: order.status,
        items: items.length > 0 ? items.map((item: any) => ({
          productId: item.productId,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
        })) : [{ productId: 0, quantity: 1, unitPrice: 0 }],
      })
    } catch (error) {
      console.error("Failed to load order items:", error)
    }
    setOpen(true)
    setIsEditing(true)
  }

  const onSubmit = async (data: SalesOrderData) => {
    setLoadingSubmit(true)
    try {
      const total = data.items.reduce((sum, item) => sum + (item.quantity * item.unitPrice), 0)
      let newOrder
      if (isEditing && selectedOrder) {
        const orderRes = await fetch(`/api/sales-orders?id=${selectedOrder.id}`, {
          method: "PUT",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            customerId: data.customerId,
            orderDate: format(data.orderDate, "yyyy-MM-dd"),
            status: data.status,
            totalAmount: total,
          }),
        })
        if (!orderRes.ok) throw new Error("Update failed")
        newOrder = selectedOrder
        // Delete old items
        await fetch(`/api/sales-order-items?salesOrderId=${selectedOrder.id}`, { method: "DELETE" })
        // Post new items
        for (const item of data.items) {
          await fetch("/api/sales-order-items", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
              salesOrderId: selectedOrder.id,
              productId: item.productId,
              quantity: item.quantity,
              unitPrice: item.unitPrice,
            }),
          })
        }
      } else {
        const orderRes = await fetch("/api/sales-orders", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            customerId: data.customerId,
            orderDate: format(data.orderDate, "yyyy-MM-dd"),
            status: data.status,
            totalAmount: total,
          }),
        })
        newOrder = await orderRes.json()
        for (const item of data.items) {
          await fetch("/api/sales-order-items", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
              salesOrderId: newOrder.id,
              productId: item.productId,
              quantity: item.quantity,
              unitPrice: item.unitPrice,
            }),
          })
        }
      }
      form.reset()
      setOpen(false)
      setIsEditing(false)
      setSelectedOrder(null)
      fetchData()
    } catch (error) {
      console.error(error)
    }
    setLoadingSubmit(false)
  }

  const handleDelete = async (id: number) => {
    setDeleteId(id)
    const res = await fetch(`/api/sales-orders?id=${id}`, { method: "DELETE" })
    if (res.ok) {
      fetchData()
      setDeleteId(null)
    }
  }

  const generateInvoice = (order: any) => {
    // Remove this function, repurpose to edit
  }

  const printInvoice = () => {
    // Remove this
  }

  if (loading) {
    return (
      <div className="container mx-auto py-10">
        <div className="grid gap-4 md:grid-cols-3 lg:grid-cols-4">
          {[...Array(4)].map((_, i) => (
            <Skeleton key={i} className="h-32 w-full" />
          ))}
        </div>
      </div>
    )
  }

  return (
    <div className="container mx-auto py-10 max-w-7xl">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-3xl font-bold">销售订单管理</h1>
        <div className="flex gap-2">
          <Button onClick={handleOpenCustomerDialog}>
            <Plus className="mr-2 h-4 w-4" /> 管理客户
          </Button>
          <Dialog open={open} onOpenChange={(val) => { setOpen(val); if (!val) { setIsEditing(false); setSelectedOrder(null); form.reset(); } }}>
            <DialogTrigger asChild>
              <Button>
                <Plus className="mr-2 h-4 w-4" /> 新建销售订单
              </Button>
            </DialogTrigger>
            <DialogContent className="max-w-4xl max-h-[80vh] overflow-y-auto">
              <DialogHeader>
                <DialogTitle>{isEditing ? `编辑销售订单 #${selectedOrder?.id}` : "新建销售订单"}</DialogTitle>
              </DialogHeader>
              <Form {...form}>
                <form onSubmit={form.handleSubmit(onSubmit)} className="space-y-4">
                  <FormField
                    control={form.control}
                    name="customerId"
                    render={({ field }) => (
                      <FormItem>
                        <FormLabel>客户</FormLabel>
                        <Select onValueChange={(value) => field.onChange(parseInt(value))} value={field.value.toString()}>
                          <FormControl>
                            <SelectTrigger>
                              <SelectValue placeholder="选择客户" />
                            </SelectTrigger>
                          </FormControl>
                          <SelectContent>
                            {customers.map((customer: any) => (
                              <SelectItem key={customer.id} value={customer.id.toString()}>
                                {customer.name}
                              </SelectItem>
                            ))}
                          </SelectContent>
                        </Select>
                        <FormMessage />
                      </FormItem>
                    )}
                  />
                  <FormField
                    control={form.control}
                    name="orderDate"
                    render={({ field }) => (
                      <FormItem className="flex flex-col">
                        <FormLabel>订单日期</FormLabel>
                        <Popover open={orderDatePopover} onOpenChange={setOrderDatePopover}>
                          <PopoverTrigger asChild>
                            <FormControl>
                              <Button
                                variant="outline"
                                className={cn(
                                  "w-full pl-3 text-left font-normal",
                                  !field.value && "text-muted-foreground"
                                )}
                              >
                                {field.value ? (
                                  format(field.value, "PPP")
                                ) : (
                                  <span>选择日期</span>
                                )}
                                <CalendarIcon className="ml-auto h-4 w-4 opacity-50" />
                              </Button>
                            </FormControl>
                          </PopoverTrigger>
                          <PopoverContent className="w-auto p-0" align="start">
                            <Calendar
                              mode="single"
                              selected={field.value}
                              onSelect={field.onChange}
                              initialFocus
                            />
                          </PopoverContent>
                        </Popover>
                        <FormMessage />
                      </FormItem>
                    )}
                  />
                  <FormField
                    control={form.control}
                    name="status"
                    render={({ field }) => (
                      <FormItem>
                        <FormLabel>状态</FormLabel>
                        <Select onValueChange={field.onChange} defaultValue={field.value || "pending"}>
                          <FormControl>
                            <SelectTrigger>
                              <SelectValue placeholder="选择状态" />
                            </SelectTrigger>
                          </FormControl>
                          <SelectContent>
                            <SelectItem value="pending">待处理</SelectItem>
                            <SelectItem value="shipped">已发货</SelectItem>
                            <SelectItem value="delivered">已交付</SelectItem>
                            <SelectItem value="cancelled">已取消</SelectItem>
                          </SelectContent>
                        </Select>
                        <FormMessage />
                      </FormItem>
                    )}
                  />
                  <div>
                    <Label>订单项目</Label>
                    {fields.map((field, index) => (
                      <div key={field.id} className="flex gap-2 items-end mt-2 p-2 border rounded">
                        <FormField
                          control={form.control}
                          name={`items.${index}.productId`}
                          render={({ field: productField }) => (
                            <FormItem className="flex-1">
                              <FormLabel>产品</FormLabel>
                              <Select onValueChange={(value) => productField.onChange(parseInt(value))} value={productField.value.toString()}>
                                <FormControl>
                                  <SelectTrigger>
                                    <SelectValue placeholder="选择产品" />
                                  </SelectTrigger>
                                </FormControl>
                                <SelectContent>
                                  {products.map((product: any) => (
                                    <SelectItem key={product.id} value={product.id.toString()}>
                                      {product.name}
                                    </SelectItem>
                                  ))}
                                </SelectContent>
                              </Select>
                              <FormMessage />
                            </FormItem>
                          )}
                        />
                        <FormField
                          control={form.control}
                          name={`items.${index}.quantity`}
                          render={({ field }) => (
                            <FormItem className="w-20">
                              <FormLabel>数量</FormLabel>
                              <FormControl>
                                <Input type="number" {...field} onChange={(e) => field.onChange(parseInt(e.target.value) || 0)} />
                              </FormControl>
                              <FormMessage />
                            </FormItem>
                          )}
                        />
                        <FormField
                          control={form.control}
                          name={`items.${index}.unitPrice`}
                          render={({ field }) => (
                            <FormItem className="flex-1">
                              <FormLabel>单价</FormLabel>
                              <FormControl>
                                <Input type="number" step="0.01" {...field} onChange={(e) => field.onChange(parseFloat(e.target.value) || 0)} />
                              </FormControl>
                              <FormMessage />
                            </FormItem>
                          )}
                        />
                        <Button type="button" variant="destructive" size="sm" onClick={() => remove(index)}>
                          <Trash2 className="h-4 w-4" />
                        </Button>
                      </div>
                    ))}
                    <Button type="button" variant="outline" onClick={() => append({ productId: 0, quantity: 1, unitPrice: 0 })} className="mt-2">
                      <Plus className="h-4 w-4 mr-2" />
                      添加项目
                    </Button>
                  </div>
                  <DialogFooter>
                    <Button type="submit" disabled={loadingSubmit}>
                      {loadingSubmit && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
                      创建订单
                    </Button>
                  </DialogFooter>
                </form>
              </Form>
            </DialogContent>
          </Dialog>
        </div>
      </div>

      <Card>
        <CardHeader>
          <CardTitle>销售订单列表</CardTitle>
          <CardDescription>管理客户订单和支付跟踪</CardDescription>
        </CardHeader>
        <CardContent>
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>编号</TableHead>
                <TableHead>客户</TableHead>
                <TableHead>日期</TableHead>
                <TableHead>总金额</TableHead>
                <TableHead>状态</TableHead>
                <TableHead>操作</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {salesOrders.map((order: any) => (
                <TableRow key={order.id}>
                  <TableCell>{order.id}</TableCell>
                  <TableCell>{order.customer?.name}</TableCell>
                  <TableCell>{order.orderDate}</TableCell>
                  <TableCell>{formatCurrency(order.totalAmount)}</TableCell>
                  <TableCell>
                    <Badge variant={order.status === 'delivered' ? 'default' : order.status === 'pending' ? 'secondary' : order.status === 'shipped' ? 'outline' : 'destructive'}>
                      {order.status === 'pending' ? '待处理' : order.status === 'shipped' ? '已发货' : order.status === 'delivered' ? '已交付' : '已取消'}
                    </Badge>
                  </TableCell>
                  <TableCell>
                    <div className="flex gap-2">
                      <Button variant="outline" size="sm" onClick={() => handleEdit(order)}>
                        <Edit className="h-4 w-4 mr-2" />
                        编辑
                      </Button>
                      <AlertDialog open={deleteId === order.id} onOpenChange={() => setDeleteId(null)}>
                        <AlertDialogTrigger asChild>
                          <Button variant="destructive" size="sm">
                            删除
                          </Button>
                        </AlertDialogTrigger>
                        <AlertDialogContent>
                          <AlertDialogHeader>
                            <AlertTitle>确认删除</AlertTitle>
                            <AlertDialogDescription>
                              确定删除订单 {order.id} 吗？
                            </AlertDialogDescription>
                          </AlertDialogHeader>
                          <AlertDialogFooter>
                            <AlertDialogCancel>取消</AlertDialogCancel>
                            <AlertDialogAction onClick={() => handleDelete(order.id)}>删除</AlertDialogAction>
                          </AlertDialogFooter>
                        </AlertDialogContent>
                      </AlertDialog>
                    </div>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </CardContent>
      </Card>

      {/* Customers Management Section */}
      <Card className="mt-8">
        <CardHeader>
          <CardTitle>客户管理</CardTitle>
          <CardDescription>添加、编辑和删除客户信息</CardDescription>
        </CardHeader>
        <CardContent>
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>编号</TableHead>
                <TableHead>名称</TableHead>
                <TableHead>联系方式</TableHead>
                <TableHead>操作</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {customers.map((customer: any) => (
                <TableRow key={customer.id}>
                  <TableCell>{customer.id}</TableCell>
                  <TableCell>{customer.name}</TableCell>
                  <TableCell>{customer.contact || "未提供"}</TableCell>
                  <TableCell>
                    <div className="flex gap-2">
                      <Button size="sm" variant="outline" onClick={() => handleEditCustomer(customer)}>
                        <Edit className="h-4 w-4 mr-2" />
                        编辑
                      </Button>
                      <AlertDialog open={deleteCustomerId === customer.id} onOpenChange={() => setDeleteCustomerId(null)}>
                        <AlertDialogTrigger asChild>
                          <Button size="sm" variant="destructive">删除</Button>
                        </AlertDialogTrigger>
                        <AlertDialogContent>
                          <AlertDialogHeader>
                            <AlertTitle>确认删除</AlertTitle>
                            <AlertDialogDescription>
                              确定删除客户 {customer.name} 吗？此操作不可逆转。
                            </AlertDialogDescription>
                          </AlertDialogHeader>
                          <AlertDialogFooter>
                            <AlertDialogCancel>取消</AlertDialogCancel>
                            <AlertDialogAction onClick={() => handleDeleteCustomer(customer.id)}>删除</AlertDialogAction>
                          </AlertDialogFooter>
                        </AlertDialogContent>
                      </AlertDialog>
                    </div>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </CardContent>
      </Card>

      {/* Customer Dialog */}
      <Dialog open={customerDialogOpen} onOpenChange={setCustomerDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>{editCustomerId ? "编辑客户" : "添加客户"}</DialogTitle>
          </DialogHeader>
          <Form {...customerForm}>
            <form onSubmit={customerForm.handleSubmit(onCustomerSubmit)} className="space-y-4">
              <FormField
                control={customerForm.control}
                name="name"
                render={({ field }) => (
                  <FormItem>
                    <FormLabel>客户名称</FormLabel>
                    <FormControl>
                      <Input placeholder="输入客户名称" {...field} />
                    </FormControl>
                    <FormMessage />
                  </FormItem>
                )}
              />
              <FormField
                control={customerForm.control}
                name="contact"
                render={({ field }) => (
                  <FormItem>
                    <FormLabel>联系方式（可选）</FormLabel>
                    <FormControl>
                      <Input placeholder="输入联系方式，如邮箱或电话" {...field} />
                    </FormControl>
                    <FormMessage />
                  </FormItem>
                )}
              />
              <DialogFooter>
                <Button type="submit" disabled={customerLoading}>
                  {customerLoading && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
                  {editCustomerId ? "更新" : "创建"}
                </Button>
              </DialogFooter>
            </form>
          </Form>
        </DialogContent>
      </Dialog>

      {/* Invoice Dialog */}
      <Dialog open={invoiceOpen} onOpenChange={setInvoiceOpen}>
        <DialogContent className="max-w-2xl">
          {selectedOrder && (
            <div className="print:invoice">
              <DialogHeader>
                <DialogTitle>发票 #{selectedOrder.id}</DialogTitle>
              </DialogHeader>
              <div className="space-y-4">
                <div>
                  <h3>客户: {selectedOrder.customer?.name}</h3>
                  <p>日期: {selectedOrder.orderDate}</p>
                  <p>总金额: {formatCurrency(selectedOrder.totalAmount)}</p>
                  <p>状态: {
                    selectedOrder.status === 'pending' ? '待处理' : 
                    selectedOrder.status === 'shipped' ? '已发货' : 
                    selectedOrder.status === 'delivered' ? '已交付' : 
                    '已取消'
                  }</p>
                </div>
                <div>
                  <h4>订单项目</h4>
                  <ul>
                    <li>项目列表（待获取明细）</li>
                  </ul>
                </div>
              </div>
              <DialogFooter>
                <Button onClick={printInvoice}>打印/下载</Button>
              </DialogFooter>
            </div>
          )}
        </DialogContent>
      </Dialog>
    </div>
  )
}