"use client"

import { useState, useEffect } from "react"
import { Button } from "@/components/ui/button"
import { Input } from "@/components/ui/input"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table"
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from "@/components/ui/dialog"
import { Label } from "@/components/ui/label"
import { Badge } from "@/components/ui/badge"
import { AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle as AlertTitle, AlertDialogTrigger } from "@/components/ui/alert-dialog"
import { Skeleton } from "@/components/ui/skeleton"
import { Plus, Search, Edit, Trash2, Loader2 } from "lucide-react"
import { useForm } from "react-hook-form"
import { zodResolver } from "@hookform/resolvers/zod"
import * as z from "zod"
import { Form, FormControl, FormField, FormItem, FormLabel, FormMessage } from "@/components/ui/form"

const productSchema = z.object({
  name: z.string().min(1, "产品名称必填"),
  description: z.string().optional(),
  price: z.number().min(0.01, "价格必须大于0"),
  stockQuantity: z.number().min(0, "库存必须非负").optional(),
})

type ProductFormData = z.infer<typeof productSchema>

export default function Home() {
  const [products, setProducts] = useState<any[]>([])
  const [summary, setSummary] = useState<any>(null)
  const [searchTerm, setSearchTerm] = useState("")
  const [loading, setLoading] = useState(true)
  const [open, setOpen] = useState(false)
  const [editMode, setEditMode] = useState(false)
  const [editingProduct, setEditingProduct] = useState<any>(null)
  const [deleteId, setDeleteId] = useState<number | null>(null)
  const [loadingSubmit, setLoadingSubmit] = useState(false)

  const form = useForm<ProductFormData>({
    resolver: zodResolver(productSchema),
    defaultValues: {
      name: "",
      description: "",
      price: 0,
      stockQuantity: 0,
    },
  })

  // Currency formatter for consistent, locale-friendly display
  const formatCurrency = (value: number) =>
    new Intl.NumberFormat("zh-CN", {
      style: "currency",
      currency: "CNY",
      maximumFractionDigits: 2,
    }).format(value)

  useEffect(() => {
    fetchData()
  }, [searchTerm])

  const fetchData = async () => {
    setLoading(true)
    const params = new URLSearchParams(searchTerm ? { search: searchTerm } : {})
    const [productsRes, summaryRes] = await Promise.all([
      fetch(`/api/products?${params}`),
      fetch("/api/reports/inventory-summary"),
    ])
    if (productsRes.ok) {
      setProducts(await productsRes.json())
    }
    if (summaryRes.ok) {
      setSummary(await summaryRes.json())
    }
    setLoading(false)
  }

  const onSubmit = async (data: ProductFormData) => {
    setLoadingSubmit(true)
    const method = editMode ? "PUT" : "POST"
    const url = editMode ? `/api/products?id=${editingProduct.id}` : "/api/products"
    try {
      const res = await fetch(url, {
        method,
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(data),
      })
      if (res.ok) {
        form.reset()
        setOpen(false)
        setEditMode(false)
        setEditingProduct(null)
        fetchData()
      }
    } catch (error) {
      console.error(error)
    }
    setLoadingSubmit(false)
  }

  const handleEdit = (product: any) => {
    setEditingProduct(product)
    form.reset({
      name: product.name,
      description: product.description || "",
      price: product.price,
      stockQuantity: product.stockQuantity || 0,
    })
    setEditMode(true)
    setOpen(true)
  }

  const handleDelete = async (id: number) => {
    const res = await fetch(`/api/products?id=${id}`, { method: "DELETE" })
    if (res.ok) {
      fetchData()
      setDeleteId(null)
    }
  }

  if (loading) {
    return (
      <div className="container mx-auto py-10">
        <Skeleton className="h-12 w-48 mb-6" />
        <div className="grid gap-6 md:grid-cols-4">
          {[...Array(8)].map((_, i) => (
            <Card key={i}>
              <CardContent className="p-6">
                <Skeleton className="h-4 w-3/4 mb-2" />
                <Skeleton className="h-4 w-1/2" />
              </CardContent>
            </Card>
          ))}
        </div>
        <Skeleton className="h-64 w-full mt-6" />
      </div>
    )
  }

  return (
    <div className="container mx-auto py-10 max-w-7xl">
      <div className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4 mb-8">
        <div>
          <h1 className="text-3xl font-bold tracking-tight text-foreground">库存管理</h1>
          <p className="text-muted-foreground">管理产品列表、库存水平和搜索功能</p>
        </div>
        <div className="flex gap-2">
          <div className="relative flex-1 max-w-sm">
            <Search className="absolute left-3 top-3 h-4 w-4 text-muted-foreground" />
            <Input
              placeholder="搜索产品..."
              className="pl-10"
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
            />
          </div>
          <Dialog open={open} onOpenChange={setOpen}>
            <DialogTrigger asChild>
              <Button className="bg-primary text-primary-foreground hover:bg-primary/90">
                <Plus className="mr-2 h-4 w-4" />
                {editMode ? "编辑产品" : "添加产品"}
              </Button>
            </DialogTrigger>
            <DialogContent className="sm:max-w-md bg-card text-card-foreground border-border">
              <DialogHeader>
                <DialogTitle className="text-foreground">{editMode ? "编辑产品" : "添加新产品"}</DialogTitle>
              </DialogHeader>
              <Form {...form}>
                <form className="space-y-4" onSubmit={form.handleSubmit(onSubmit)}>
                  <FormField
                    control={form.control}
                    name="name"
                    render={({ field }) => (
                      <FormItem>
                        <FormLabel className="text-foreground">产品名称</FormLabel>
                        <FormControl>
                          <Input placeholder="输入产品名称" className="bg-background text-foreground border-input" {...field} />
                        </FormControl>
                        <FormMessage className="text-destructive" />
                      </FormItem>
                    )}
                  />
                  <FormField
                    control={form.control}
                    name="description"
                    render={({ field }) => (
                      <FormItem>
                        <FormLabel className="text-foreground">描述 (可选)</FormLabel>
                        <FormControl>
                          <Input placeholder="产品描述" className="bg-background text-foreground border-input" {...field} />
                        </FormControl>
                        <FormMessage className="text-destructive" />
                      </FormItem>
                    )}
                  />
                  <div className="grid grid-cols-2 gap-4">
                    <FormField
                      control={form.control}
                      name="price"
                      render={({ field }) => (
                        <FormItem>
                          <FormLabel className="text-foreground">价格 (¥)</FormLabel>
                          <FormControl>
                            <Input type="number" step="0.01" placeholder="0.00" className="bg-background text-foreground border-input" {...field} onChange={e => field.onChange(parseFloat(e.target.value) || 0)} />
                          </FormControl>
                          <FormMessage className="text-destructive" />
                        </FormItem>
                      )}
                    />
                    <FormField
                      control={form.control}
                      name="stockQuantity"
                      render={({ field }) => (
                        <FormItem>
                          <FormLabel className="text-foreground">库存数量</FormLabel>
                          <FormControl>
                            <Input type="number" placeholder="0" className="bg-background text-foreground border-input" {...field} onChange={e => field.onChange(parseInt(e.target.value) || 0)} />
                          </FormControl>
                          <FormMessage className="text-destructive" />
                        </FormItem>
                      )}
                    />
                  </div>
                  <DialogFooter>
                    <Button type="submit" disabled={loadingSubmit} className="bg-primary text-primary-foreground hover:bg-primary/90">
                      {loadingSubmit ? <Loader2 className="mr-2 h-4 w-4 animate-spin" /> : null}
                      {editMode ? "更新" : "创建"}
                    </Button>
                  </DialogFooter>
                </form>
              </Form>
            </DialogContent>
          </Dialog>
        </div>
      </div>

      {/* Summary Cards */}
      {summary && (
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6 mb-8">
          <Card className="bg-card text-card-foreground border-border shadow-sm">
            <CardHeader className="pb-3">
              <CardTitle className="text-sm font-medium text-foreground">总产品数</CardTitle>
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-primary">{summary.summary.totalProducts}</div>
            </CardContent>
          </Card>
          <Card className="transition-shadow hover:shadow-md bg-card text-card-foreground border-border">
            <CardHeader className="pb-3">
              <CardTitle className="text-sm font-medium text-destructive">低库存产品</CardTitle>
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-destructive">{summary.summary.lowStockCount}</div>
            </CardContent>
          </Card>
          <Card className="transition-shadow hover:shadow-md bg-card text-card-foreground border-border">
            <CardHeader className="pb-3">
              <CardTitle className="text-sm font-medium text-foreground">低库存总价值</CardTitle>
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-primary">{formatCurrency(summary.summary.totalValue)}</div>
            </CardContent>
          </Card>
        </div>
      )}

      {/* Products Table */}
      <Card className="border-0 shadow-sm bg-card text-card-foreground">
        <CardHeader>
          <CardTitle className="text-foreground">产品列表</CardTitle>
          <CardDescription className="text-muted-foreground">查看和管理您的库存</CardDescription>
        </CardHeader>
        <CardContent>
          <Table>
            <TableHeader>
              <TableRow className="bg-muted/50">
                <TableHead className="text-foreground font-semibold">名称</TableHead>
                <TableHead className="text-foreground font-semibold">描述</TableHead>
                <TableHead className="text-right text-foreground font-semibold">价格 (¥)</TableHead>
                <TableHead className="text-right text-foreground font-semibold">库存</TableHead>
                <TableHead className="text-foreground font-semibold">操作</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {products.length === 0 ? (
                <TableRow>
                  <TableCell colSpan={5} className="text-center py-8 text-muted-foreground">
                    无产品 {searchTerm && <span>(搜索: "{searchTerm}")</span>}
                  </TableCell>
                </TableRow>
              ) : (
                products.map((product) => (
                  <TableRow key={product.id} className="hover:bg-accent/40 border-b border-border">
                    <TableCell className="font-medium text-foreground">{product.name}</TableCell>
                    <TableCell className="text-muted-foreground">{product.description || "-"}</TableCell>
                    <TableCell className="text-right text-primary font-semibold">{formatCurrency(product.price)}</TableCell>
                    <TableCell className="text-right">
                      <Badge variant={product.stockQuantity < 10 ? "destructive" : "secondary"} className={product.stockQuantity < 10 ? "px-2 py-1" : ""}>
                        {product.stockQuantity}
                      </Badge>
                    </TableCell>
                    <TableCell>
                      <div className="flex gap-2">
                        <Button variant="outline" size="sm" onClick={() => handleEdit(product)} className="border-border text-foreground hover:bg-accent hover:text-foreground">
                          <Edit className="h-4 w-4" />
                        </Button>
                        <AlertDialog open={deleteId === product.id} onOpenChange={() => setDeleteId(null)}>
                          <AlertDialogTrigger asChild>
                            <Button variant="destructive" size="sm" className="bg-destructive text-destructive-foreground hover:bg-destructive/90">
                              <Trash2 className="h-4 w-4" />
                            </Button>
                          </AlertDialogTrigger>
                          <AlertDialogContent className="bg-card text-card-foreground border-border">
                            <AlertDialogHeader>
                              <AlertTitle className="text-foreground">确认删除</AlertTitle>
                              <AlertDialogDescription className="text-muted-foreground">
                                确定要删除产品 "{product.name}" 吗？此操作不可逆。
                              </AlertDialogDescription>
                            </AlertDialogHeader>
                            <AlertDialogFooter>
                              <AlertDialogCancel className="border-border text-muted-foreground hover:bg-accent">取消</AlertDialogCancel>
                              <AlertDialogAction onClick={() => handleDelete(product.id)} className="bg-destructive text-destructive-foreground hover:bg-destructive/90">删除</AlertDialogAction>
                            </AlertDialogFooter>
                          </AlertDialogContent>
                        </AlertDialog>
                      </div>
                    </TableCell>
                  </TableRow>
                ))
              )}
            </TableBody>
          </Table>
        </CardContent>
      </Card>
    </div>
  )
}