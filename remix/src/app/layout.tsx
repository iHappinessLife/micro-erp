import type { Metadata } from "next";
import "./globals.css";
import VisualEditsMessenger from "../visual-edits/VisualEditsMessenger";
import ErrorReporter from "@/components/ErrorReporter";
import Script from "next/script";
import Link from "next/link";
import { Package, ShoppingBag, ShoppingCart, BarChart3, Building2 } from "lucide-react";

export const metadata: Metadata = {
  title: "\u5FAE\xB7\u8FDB\u9500\u5B58",
  description: "基于Next.js的进销存管理系统"
};

export default function RootLayout({
  children


}: Readonly<{children: React.ReactNode;}>) {
  return (
    <html lang="zh-CN">
      <body className="antialiased">
        <ErrorReporter />
        <nav className="bg-background border-b shadow-sm">
          <div className="container mx-auto px-4 py-3 flex justify-between items-center max-w-7xl">
            <Link href="/" className="text-xl font-bold text-primary !whitespace-pre-line">
              <Building2 className="h-5 w-5 inline mr-2" />
              鸿蒙Next 进销存系统
            </Link>
            <div className="flex gap-6">
              <Link href="/" className="hover:underline text-foreground !whitespace-pre-line flex items-center gap-2">
                <Package className="h-4 w-4" />
                库存
              </Link>
              <Link href="/purchases" className="hover:underline text-foreground !whitespace-pre-line flex items-center gap-2">
                <ShoppingBag className="h-4 w-4" />
                采购
              </Link>
              <Link href="/sales" className="hover:underline text-foreground !whitespace-pre-line flex items-center gap-2">
                <ShoppingCart className="h-4 w-4" />
                销售
              </Link>
              <Link href="/reports" className="hover:underline text-foreground !whitespace-pre-line flex items-center gap-2">
                <BarChart3 className="h-4 w-4" />
                报表
              </Link>
            </div>
          </div>
        </nav>
        <main className="min-h-screen bg-background">
          {children}
        </main>
        <Script
          src="https://slelguoygbfzlpylpxfs.supabase.co/storage/v1/object/public/scripts//route-messenger.js"
          strategy="afterInteractive"
          data-target-origin="*"
          data-message-type="ROUTE_CHANGE"
          data-include-search-params="true"
          data-only-in-iframe="true"
          data-debug="true"
          data-custom-data='{"appName": "YourApp", "version": "1.0.0", "greeting": "hi"}' />

        <VisualEditsMessenger />
      </body>
    </html>);

}