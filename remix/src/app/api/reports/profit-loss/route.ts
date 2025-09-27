import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { salesOrders, salesOrderItems, purchaseOrders, purchaseOrderItems, products } from '@/db/schema';
import { eq, and, gte, lte, sql } from 'drizzle-orm';

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const startDate = searchParams.get('startDate');
    const endDate = searchParams.get('endDate');
    const detailed = searchParams.get('detailed') === 'true';

    // Validate date format if provided
    if (startDate && !/^\d{4}-\d{2}-\d{2}$/.test(startDate)) {
      return NextResponse.json({
        error: "Invalid startDate format. Use YYYY-MM-DD",
        code: "INVALID_DATE_FORMAT"
      }, { status: 400 });
    }

    if (endDate && !/^\d{4}-\d{2}-\d{2}$/.test(endDate)) {
      return NextResponse.json({
        error: "Invalid endDate format. Use YYYY-MM-DD",
        code: "INVALID_DATE_FORMAT"
      }, { status: 400 });
    }

    // Build date conditions
    const dateConditions = [];
    if (startDate) {
      dateConditions.push(gte(salesOrders.orderDate, startDate));
    }
    if (endDate) {
      dateConditions.push(lte(salesOrders.orderDate, endDate));
    }

    const purchaseDateConditions = [];
    if (startDate) {
      purchaseDateConditions.push(gte(purchaseOrders.orderDate, startDate));
    }
    if (endDate) {
      purchaseDateConditions.push(lte(purchaseOrders.orderDate, endDate));
    }

    // Calculate total revenue from delivered sales orders
    let revenueQuery = db
      .select({
        totalRevenue: sql<number>`COALESCE(SUM(${salesOrders.totalAmount}), 0)`.as('totalRevenue')
      })
      .from(salesOrders)
      .where(and(
        eq(salesOrders.status, 'delivered'),
        ...dateConditions
      ));

    const revenueResult = await revenueQuery;
    const totalRevenue = revenueResult[0]?.totalRevenue || 0;

    // Calculate total costs from received purchase orders
    let costQuery = db
      .select({
        totalCosts: sql<number>`COALESCE(SUM(${purchaseOrders.totalAmount}), 0)`.as('totalCosts')
      })
      .from(purchaseOrders)
      .where(and(
        eq(purchaseOrders.status, 'received'),
        ...purchaseDateConditions
      ));

    const costResult = await costQuery;
    const totalCosts = costResult[0]?.totalCosts || 0;

    // Calculate gross profit and profit margin
    const grossProfit = totalRevenue - totalCosts;
    const profitMargin = totalRevenue > 0 ? (grossProfit / totalRevenue) * 100 : 0;

    // Get revenue breakdown
    const revenueBreakdownQuery = db
      .select({
        orderId: salesOrders.id,
        orderDate: salesOrders.orderDate,
        amount: salesOrders.totalAmount,
        customerId: salesOrders.customerId
      })
      .from(salesOrders)
      .where(and(
        eq(salesOrders.status, 'delivered'),
        ...dateConditions
      ))
      .orderBy(salesOrders.orderDate);

    const revenueBreakdown = await revenueBreakdownQuery;

    // Get cost breakdown
    const costBreakdownQuery = db
      .select({
        orderId: purchaseOrders.id,
        orderDate: purchaseOrders.orderDate,
        amount: purchaseOrders.totalAmount,
        supplierId: purchaseOrders.supplierId
      })
      .from(purchaseOrders)
      .where(and(
        eq(purchaseOrders.status, 'received'),
        ...purchaseDateConditions
      ))
      .orderBy(purchaseOrders.orderDate);

    const costBreakdown = await costBreakdownQuery;

    const response = {
      totalRevenue: Number(totalRevenue.toFixed(2)),
      totalCosts: Number(totalCosts.toFixed(2)),
      grossProfit: Number(grossProfit.toFixed(2)),
      profitMargin: Number(profitMargin.toFixed(2)),
      revenueBreakdown,
      costBreakdown
    };

    // Add detailed product-level profitability if requested
    if (detailed) {
      // Get revenue by product from delivered sales
      const productRevenueQuery = db
        .select({
          productId: salesOrderItems.productId,
          productName: products.name,
          totalRevenue: sql<number>`COALESCE(SUM(${salesOrderItems.quantity} * ${salesOrderItems.unitPrice}), 0)`.as('totalRevenue'),
          totalQuantitySold: sql<number>`COALESCE(SUM(${salesOrderItems.quantity}), 0)`.as('totalQuantitySold')
        })
        .from(salesOrderItems)
        .leftJoin(salesOrders, eq(salesOrderItems.salesOrderId, salesOrders.id))
        .leftJoin(products, eq(salesOrderItems.productId, products.id))
        .where(and(
          eq(salesOrders.status, 'delivered'),
          ...dateConditions
        ))
        .groupBy(salesOrderItems.productId, products.name);

      const productRevenue = await productRevenueQuery;

      // Get costs by product from received purchases
      const productCostQuery = db
        .select({
          productId: purchaseOrderItems.productId,
          productName: products.name,
          totalCost: sql<number>`COALESCE(SUM(${purchaseOrderItems.quantity} * ${purchaseOrderItems.unitPrice}), 0)`.as('totalCost'),
          totalQuantityPurchased: sql<number>`COALESCE(SUM(${purchaseOrderItems.quantity}), 0)`.as('totalQuantityPurchased')
        })
        .from(purchaseOrderItems)
        .leftJoin(purchaseOrders, eq(purchaseOrderItems.purchaseOrderId, purchaseOrders.id))
        .leftJoin(products, eq(purchaseOrderItems.productId, products.id))
        .where(and(
          eq(purchaseOrders.status, 'received'),
          ...purchaseDateConditions
        ))
        .groupBy(purchaseOrderItems.productId, products.name);

      const productCosts = await productCostQuery;

      // Combine revenue and cost data by product
      const productProfitability = [];
      const revenueMap = new Map(productRevenue.map(p => [p.productId, p]));
      const costMap = new Map(productCosts.map(p => [p.productId, p]));

      // Get all unique product IDs
      const allProductIds = new Set([
        ...productRevenue.map(p => p.productId),
        ...productCosts.map(p => p.productId)
      ]);

      for (const productId of allProductIds) {
        const revenueData = revenueMap.get(productId);
        const costData = costMap.get(productId);

        const revenue = revenueData?.totalRevenue || 0;
        const cost = costData?.totalCost || 0;
        const profit = revenue - cost;
        const margin = revenue > 0 ? (profit / revenue) * 100 : 0;

        productProfitability.push({
          productId,
          productName: revenueData?.productName || costData?.productName || 'Unknown Product',
          totalRevenue: Number(revenue.toFixed(2)),
          totalCost: Number(cost.toFixed(2)),
          grossProfit: Number(profit.toFixed(2)),
          profitMargin: Number(margin.toFixed(2)),
          quantitySold: revenueData?.totalQuantitySold || 0,
          quantityPurchased: costData?.totalQuantityPurchased || 0
        });
      }

      // Sort by profit descending
      productProfitability.sort((a, b) => b.grossProfit - a.grossProfit);

      response.productProfitability = productProfitability;
    }

    return NextResponse.json(response);

  } catch (error) {
    console.error('GET profit/loss report error:', error);
    return NextResponse.json({
      error: 'Internal server error: ' + error
    }, { status: 500 });
  }
}