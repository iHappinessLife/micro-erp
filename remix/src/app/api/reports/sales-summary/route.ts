import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { salesOrders } from '@/db/schema';
import { eq, gte, lte, and, sql, count, sum } from 'drizzle-orm';

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const startDateParam = searchParams.get('startDate');
    const endDateParam = searchParams.get('endDate');
    const groupBy = searchParams.get('groupBy') || 'total';

    // Default to last 30 days if no dates provided
    const endDate = endDateParam || new Date().toISOString().split('T')[0];
    const startDate = startDateParam || new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString().split('T')[0];

    // Validate date format
    const dateRegex = /^\d{4}-\d{2}-\d{2}$/;
    if (!dateRegex.test(startDate) || !dateRegex.test(endDate)) {
      return NextResponse.json({ 
        error: "Invalid date format. Use YYYY-MM-DD",
        code: "INVALID_DATE_FORMAT" 
      }, { status: 400 });
    }

    // Validate groupBy parameter
    const validGroupBy = ['total', 'daily', 'weekly', 'monthly'];
    if (!validGroupBy.includes(groupBy)) {
      return NextResponse.json({ 
        error: "Invalid groupBy parameter. Use: total, daily, weekly, monthly",
        code: "INVALID_GROUP_BY" 
      }, { status: 400 });
    }

    // Base query conditions
    const dateConditions = and(
      gte(salesOrders.orderDate, startDate),
      lte(salesOrders.orderDate, endDate)
    );

    // Get overall totals
    const overallStats = await db
      .select({
        totalOrders: count(salesOrders.id),
        totalAmount: sql<number>`COALESCE(SUM(${salesOrders.totalAmount}), 0)`,
      })
      .from(salesOrders)
      .where(dateConditions);

    // Get orders by status
    const statusBreakdown = await db
      .select({
        status: salesOrders.status,
        orderCount: count(salesOrders.id),
        totalAmount: sql<number>`COALESCE(SUM(${salesOrders.totalAmount}), 0)`,
      })
      .from(salesOrders)
      .where(dateConditions)
      .groupBy(salesOrders.status);

    // Create ordersByStatus object with all statuses
    const ordersByStatus = {
      pending: 0,
      shipped: 0,
      delivered: 0,
      cancelled: 0
    };

    const statusAmounts = {
      pending: 0,
      shipped: 0,
      delivered: 0,
      cancelled: 0
    };

    statusBreakdown.forEach(item => {
      if (item.status in ordersByStatus) {
        ordersByStatus[item.status as keyof typeof ordersByStatus] = item.orderCount;
        statusAmounts[item.status as keyof typeof statusAmounts] = item.totalAmount;
      }
    });

    const totalOrders = overallStats[0]?.totalOrders || 0;
    const totalAmount = overallStats[0]?.totalAmount || 0;
    const avgOrderValue = totalOrders > 0 ? totalAmount / totalOrders : 0;

    let groupedData = null;

    // Handle grouped data if not 'total'
    if (groupBy !== 'total') {
      let dateFormat: string;
      let groupLabel: string;

      switch (groupBy) {
        case 'daily':
          dateFormat = '%Y-%m-%d';
          groupLabel = 'date';
          break;
        case 'weekly':
          dateFormat = '%Y-W%W';
          groupLabel = 'week';
          break;
        case 'monthly':
          dateFormat = '%Y-%m';
          groupLabel = 'month';
          break;
        default:
          dateFormat = '%Y-%m-%d';
          groupLabel = 'date';
      }

      const groupedResults = await db
        .select({
          period: sql<string>`strftime('${dateFormat}', ${salesOrders.orderDate})`,
          totalOrders: count(salesOrders.id),
          totalAmount: sql<number>`COALESCE(SUM(${salesOrders.totalAmount}), 0)`,
          pendingCount: sql<number>`SUM(CASE WHEN ${salesOrders.status} = 'pending' THEN 1 ELSE 0 END)`,
          shippedCount: sql<number>`SUM(CASE WHEN ${salesOrders.status} = 'shipped' THEN 1 ELSE 0 END)`,
          deliveredCount: sql<number>`SUM(CASE WHEN ${salesOrders.status} = 'delivered' THEN 1 ELSE 0 END)`,
          cancelledCount: sql<number>`SUM(CASE WHEN ${salesOrders.status} = 'cancelled' THEN 1 ELSE 0 END)`,
          pendingAmount: sql<number>`COALESCE(SUM(CASE WHEN ${salesOrders.status} = 'pending' THEN ${salesOrders.totalAmount} ELSE 0 END), 0)`,
          shippedAmount: sql<number>`COALESCE(SUM(CASE WHEN ${salesOrders.status} = 'shipped' THEN ${salesOrders.totalAmount} ELSE 0 END), 0)`,
          deliveredAmount: sql<number>`COALESCE(SUM(CASE WHEN ${salesOrders.status} = 'delivered' THEN ${salesOrders.totalAmount} ELSE 0 END), 0)`,
          cancelledAmount: sql<number>`COALESCE(SUM(CASE WHEN ${salesOrders.status} = 'cancelled' THEN ${salesOrders.totalAmount} ELSE 0 END), 0)`,
        })
        .from(salesOrders)
        .where(dateConditions)
        .groupBy(sql`strftime('${dateFormat}', ${salesOrders.orderDate})`)
        .orderBy(sql`strftime('${dateFormat}', ${salesOrders.orderDate})`);

      groupedData = groupedResults.map(item => ({
        [groupLabel]: item.period,
        totalOrders: item.totalOrders,
        totalAmount: item.totalAmount,
        avgOrderValue: item.totalOrders > 0 ? item.totalAmount / item.totalOrders : 0,
        ordersByStatus: {
          pending: item.pendingCount,
          shipped: item.shippedCount,
          delivered: item.deliveredCount,
          cancelled: item.cancelledCount
        },
        amountsByStatus: {
          pending: item.pendingAmount,
          shipped: item.shippedAmount,
          delivered: item.deliveredAmount,
          cancelled: item.cancelledAmount
        }
      }));
    }

    const response = {
      period: {
        startDate,
        endDate,
        groupBy
      },
      summary: {
        totalOrders,
        totalAmount: Math.round(totalAmount * 100) / 100,
        avgOrderValue: Math.round(avgOrderValue * 100) / 100,
        ordersByStatus,
        amountsByStatus: statusAmounts
      },
      breakdown: statusBreakdown.map(item => ({
        status: item.status,
        orderCount: item.orderCount,
        totalAmount: Math.round(item.totalAmount * 100) / 100,
        avgOrderValue: item.orderCount > 0 ? Math.round((item.totalAmount / item.orderCount) * 100) / 100 : 0
      })),
      ...(groupedData && { groupedData })
    };

    return NextResponse.json(response);

  } catch (error) {
    console.error('GET sales summary error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}