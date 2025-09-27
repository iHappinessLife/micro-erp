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
import { CalendarIcon, Plus, Trash2, Loader2, Edit } from "lucide-react"
import { useForm, useFieldArray } from "react-hook-form"
import { zodResolver } from "@hookform/resolvers/zod"
import * as z from "zod"
import { Form, FormControl, FormField, FormItem, FormLabel, FormMessage } from "@/components/ui/form"
import { Badge } from "@/components/ui/badge"
import { AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle as AlertTitle, AlertDialogTrigger } from "@/components/ui/alert-dialog"
import { Skeleton } from "@/components/ui/skeleton"
import { Popover, PopoverContent, PopoverTrigger } from "@/components/ui/popover"
import { cn } from "@/lib/utils"

const purchaseOrderSchema = z.object({
  supplierId: z.number().min(1),
  orderDate: z.date(),
  status: z.enum(["pending", "received", "cancelled"]).optional(),
  items: z.array(z.object({
    productId: z.number().min(1),
    quantity: z.number().min(1),
    unitPrice: z.number().min(0.01),
  })).min(1),
})

const supplierSchema = z.object({
  name: z.string().min(1, "供应商名称不能为空"),
  contact: z.string().optional(),
})

type PurchaseOrderData = z.infer<typeof purchaseOrderSchema>
type SupplierData = z.infer<typeof supplierSchema>

export default function PurchasesPage() {
  const [purchaseOrders, setPurchaseOrders] = useState([])
  const [suppliers, setSuppliers] = useState([])
  const [products, setProducts] = useState([])
  const [loading, setLoading] = useState(true)
  const [open, setOpen] = useState(false)
  const [deleteId, setDeleteId] = useState<number | null>(null)
  const [loadingSubmit, setLoadingSubmit] = useState(false)
  const [datePickerOpen, setDatePickerOpen] = useState(false)
  const [supplierDialogOpen, setSupplierDialogOpen] = useState(false)
  const [editSupplierId, setEditSupplierId] = useState<number | null>(null)
  const [deleteSupplierId, setDeleteSupplierId] = useState<number | null>(null)
  const [supplierLoading, setSupplierLoading] = useState(false)

  // 统一人民币格式
  const formatCurrency = (value: number) =>
    new Intl.NumberFormat("zh-CN", {
      style: "currency",
      currency: "CNY",
      maximumFractionDigits: 2,
    }).format(value)

  const form = useForm<PurchaseOrderData>({
    resolver: zodResolver(purchaseOrderSchema),
    defaultValues: {
      supplierId: 0,
      orderDate: new Date(),
      status: "pending",
      items: [{ productId: 0, quantity: 1, unitPrice: 0 }],
    },
  })

  const supplierForm = useForm<SupplierData>({
    resolver: zodResolver(supplierSchema),
    defaultValues: {
      name: "",
      contact: "",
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
    const [ordersRes, suppliersRes, productsRes] = await Promise.all([
      fetch("/api/purchase-orders"),
      fetch("/api/suppliers"),
      fetch("/api/products"),
    ])
    if (ordersRes.ok) setPurchaseOrders(await ordersRes.json())
    if (suppliersRes.ok) setSuppliers(await suppliersRes.json())
    if (productsRes.ok) setProducts(await productsRes.json())
    setLoading(false)
  }

  const onSubmit = async (data: PurchaseOrderData) => {
    setLoadingSubmit(true)
    try {
      // Create order first
      const orderRes = await fetch("/api/purchase-orders", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          supplierId: data.supplierId,
          orderDate: format(data.orderDate, "yyyy-MM-dd"),
          status: data.status,
          totalAmount: data.items.reduce((sum, item) => sum + (item.quantity * item.unitPrice), 0),
        }),
      })
      const newOrder = await orderRes.json()

      // Add items
      for (const item of data.items) {
        await fetch("/api/purchase-order-items", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            purchaseOrderId: newOrder.id,
            productId: item.productId,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
          }),
        })
      }

      form.reset()
      setOpen(false)
      fetchData()
    } catch (error) {
      console.error(error)
    }
    setLoadingSubmit(false)
  }

  const handleDelete = async (id: number) => {
    const res = await fetch(`/api/purchase-orders?id=${id}`, { method: "DELETE" })
    if (res.ok) {
      fetchData()
      setDeleteId(null)
    }
  }

  // Supplier CRUD functions
  const handleOpenSupplierDialog = () => {
    setEditSupplierId(null)
    supplierForm.reset()
    setSupplierDialogOpen(true)
  }

  const handleEditSupplier = (supplier: any) => {
    setEditSupplierId(supplier.id)
    supplierForm.setValue("name", supplier.name)
    supplierForm.setValue("contact", supplier.contact || "")
    setSupplierDialogOpen(true)
  }

  const onSupplierSubmit = async (data: SupplierData) => {
    setSupplierLoading(true)
    try {
      let res
      if (editSupplierId) {
        res = await fetch(`/api/suppliers?id=${editSupplierId}`, {
          method: "PUT",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(data),
        })
      } else {
        res = await fetch("/api/suppliers", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(data),
        })
      }
      if (res.ok) {
        supplierForm.reset()
        setSupplierDialogOpen(false)
        setEditSupplierId(null)
        fetchData()
      }
    } catch (error) {
      console.error(error)
    }
    setSupplierLoading(false)
  }

  const handleDeleteSupplier = async (id: number) => {
    const res = await fetch(`/api/suppliers?id=${id}`, { method: "DELETE" })
    if (res.ok) {
      fetchData()
      setDeleteSupplierId(null)
    }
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
        <h1 className="text-3xl font-bold">采购订单管理</h1>
        <div className="flex gap-2">
          <Button onClick={handleOpenSupplierDialog}>
            <Plus className="mr-2 h-4 w-4" /> 管理供应商
          </Button>
          <Dialog open={open} onOpenChange={setOpen}>
            <DialogTrigger asChild>
              <Button>
                <Plus className="mr-2 h-4 w-4" /> 新建采购订单
              </Button>
            </DialogTrigger>
            <DialogContent className="max-w-4xl max-h-[80vh] overflow-y-auto">
              <DialogHeader>
                <DialogTitle>新建采购订单</DialogTitle>
              </DialogHeader>
              <Form {...form}>
                <form onSubmit={form.handleSubmit(onSubmit)} className="space-y-4">
                  <FormField
                    control={form.control}
                    name="supplierId"
                    render={({ field }) => (
                      <FormItem>
                        <FormLabel>供应商</FormLabel>
                        <Select onValueChange={(value) => field.onChange(parseInt(value))} value={field.value.toString()}>
                          <FormControl>
                            <SelectTrigger>
                              <SelectValue placeholder="选择供应商" />
                            </SelectTrigger>
                          </FormControl>
                          <SelectContent>
                            {suppliers.map((supplier: any) => (
                              <SelectItem key={supplier.id} value={supplier.id.toString()}>
                                {supplier.name}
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
                        <Popover open={datePickerOpen} onOpenChange={setDatePickerOpen}>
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
                                  <span>Pick a date</span>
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
          <CardTitle>采购订单列表</CardTitle>
          <CardDescription>管理您的采购订单</CardDescription>
        </CardHeader>
        <CardContent>
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>ID</TableHead>
                <TableHead>供应商</TableHead>
                <TableHead>日期</TableHead>
                <TableHead>总金额 (¥)</TableHead>
                <TableHead>状态</TableHead>
                <TableHead>操作</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {purchaseOrders.map((order: any) => (
                <TableRow key={order.id} className="hover:bg-accent/40">
                  <TableCell>{order.id}</TableCell>
                  <TableCell>{order.supplier?.name}</TableCell>
                  <TableCell>{order.orderDate}</TableCell>
                  <TableCell>{formatCurrency(order.totalAmount)}</TableCell>
                  <TableCell>
                    <Badge variant={order.status === 'received' ? 'default' : order.status === 'pending' ? 'secondary' : 'destructive'}>
                      {order.status}
                    </Badge>
                  </TableCell>
                  <TableCell>
                    <AlertDialog>
                      <AlertDialogTrigger asChild>
                        <Button variant="destructive" size="sm">删除</Button>
                      </AlertDialogTrigger>
                      <AlertDialogContent>
                        <AlertDialogHeader>
                          <AlertTitle>确认删除</AlertTitle>
                          <AlertDialogDescription>
                            此操作不可逆转，确定删除订单 {order.id} 吗？
                          </AlertDialogDescription>
                        </AlertDialogHeader>
                        <AlertDialogFooter>
                          <AlertDialogCancel>取消</AlertDialogCancel>
                          <AlertDialogAction onClick={() => handleDelete(order.id)}>删除</AlertDialogAction>
                        </AlertDialogFooter>
                      </AlertDialogContent>
                    </AlertDialog>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </CardContent>
      </Card>

      {/* Suppliers Management Section */}
      <Card className="mt-8">
        <CardHeader>
          <CardTitle>供应商管理</CardTitle>
          <CardDescription>添加、编辑和删除供应商信息</CardDescription>
        </CardHeader>
        <CardContent>
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>ID</TableHead>
                <TableHead>名称</TableHead>
                <TableHead>联系方式</TableHead>
                <TableHead>操作</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {suppliers.map((supplier: any) => (
                <TableRow key={supplier.id}>
                  <TableCell>{supplier.id}</TableCell>
                  <TableCell>{supplier.name}</TableCell>
                  <TableCell>{supplier.contact || "未提供"}</TableCell>
                  <TableCell>
                    <div className="flex gap-2">
                      <Button size="sm" variant="outline" onClick={() => handleEditSupplier(supplier)}>
                        编辑
                      </Button>
                      <AlertDialog open={deleteSupplierId === supplier.id} onOpenChange={() => setDeleteSupplierId(null)}>
                        <AlertDialogTrigger asChild>
                          <Button size="sm" variant="destructive">删除</Button>
                        </AlertDialogTrigger>
                        <AlertDialogContent>
                          <AlertDialogHeader>
                            <AlertTitle>确认删除</AlertTitle>
                            <AlertDialogDescription>
                              确定删除供应商 {supplier.name} 吗？此操作不可逆转。
                            </AlertDialogDescription>
                          </AlertDialogHeader>
                          <AlertDialogFooter>
                            <AlertDialogCancel>取消</AlertDialogCancel>
                            <AlertDialogAction onClick={() => handleDeleteSupplier(supplier.id)}>删除</AlertDialogAction>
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

      {/* Supplier Dialog */}
      <Dialog open={supplierDialogOpen} onOpenChange={setSupplierDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>{editSupplierId ? "编辑供应商" : "添加供应商"}</DialogTitle>
          </DialogHeader>
          <Form {...supplierForm}>
            <form onSubmit={supplierForm.handleSubmit(onSupplierSubmit)} className="space-y-4">
              <FormField
                control={supplierForm.control}
                name="name"
                render={({ field }) => (
                  <FormItem>
                    <FormLabel>供应商名称</FormLabel>
                    <FormControl>
                      <Input placeholder="输入供应商名称" {...field} />
                    </FormControl>
                    <FormMessage />
                  </FormItem>
                )}
              />
              <FormField
                control={supplierForm.control}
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
                <Button type="submit" disabled={supplierLoading}>
                  {supplierLoading && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
                  {editSupplierId ? "更新" : "创建"}
                </Button>
              </DialogFooter>
            </form>
          </Form>
        </DialogContent>
      </Dialog>

      <AlertDialog open={!!deleteId}>
        {deleteId && (
          <>
            <AlertDialogContent>
              <AlertDialogHeader>
                <AlertTitle>正在删除...</AlertTitle>
              </AlertDialogHeader>
              <AlertDialogDescription>
                订单已删除。
              </AlertDialogDescription>
            </AlertDialogContent>
          </>
        )}
      </AlertDialog>
    </div>
  )
}