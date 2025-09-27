import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { products } from '@/db/schema';
import { lte, asc, sql } from 'drizzle-orm';

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    
    // Get threshold parameter with default value of 10
    const thresholdParam = searchParams.get('threshold');
    const threshold = thresholdParam ? parseInt(thresholdParam) : 10;
    
    // Validate threshold parameter
    if (thresholdParam && isNaN(threshold)) {
      return NextResponse.json({ 
        error: "Threshold must be a valid number",
        code: "INVALID_THRESHOLD" 
      }, { status: 400 });
    }
    
    // Get low stock products
    const lowStockProducts = await db.select({
      id: products.id,
      name: products.name,
      stockQuantity: products.stockQuantity,
      price: products.price,
      value: sql<number>`${products.stockQuantity} * ${products.price}`
    })
    .from(products)
    .where(lte(products.stockQuantity, threshold))
    .orderBy(asc(products.stockQuantity));
    
    // Get total products count
    const totalProductsResult = await db.select({
      count: sql<number>`count(*)`
    }).from(products);
    
    const totalProducts = totalProductsResult[0]?.count || 0;
    
    // Calculate summary statistics
    const lowStockCount = lowStockProducts.length;
    const totalValue = lowStockProducts.reduce((sum, product) => {
      return sum + (product.stockQuantity * product.price);
    }, 0);
    
    // Return response with products and summary
    return NextResponse.json({
      products: lowStockProducts,
      summary: {
        totalProducts,
        lowStockCount,
        totalValue: Math.round(totalValue * 100) / 100, // Round to 2 decimal places
        threshold
      }
    });
    
  } catch (error) {
    console.error('GET error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}