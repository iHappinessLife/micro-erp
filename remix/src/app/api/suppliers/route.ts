import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { suppliers } from '@/db/schema';
import { eq, like, desc } from 'drizzle-orm';

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');
    
    // Single supplier by ID
    if (id) {
      if (!id || isNaN(parseInt(id))) {
        return NextResponse.json({ 
          error: "Valid ID is required",
          code: "INVALID_ID" 
        }, { status: 400 });
      }

      const supplier = await db.select()
        .from(suppliers)
        .where(eq(suppliers.id, parseInt(id)))
        .limit(1);

      if (supplier.length === 0) {
        return NextResponse.json({ 
          error: 'Supplier not found' 
        }, { status: 404 });
      }

      return NextResponse.json(supplier[0]);
    }

    // List suppliers with pagination and search
    const limit = Math.min(parseInt(searchParams.get('limit') || '10'), 100);
    const offset = parseInt(searchParams.get('offset') || '0');
    const search = searchParams.get('search');
    const sort = searchParams.get('sort') || 'createdAt';
    const order = searchParams.get('order') || 'desc';

    let query = db.select().from(suppliers);

    if (search) {
      query = query.where(like(suppliers.name, `%${search}%`));
    }

    // Apply sorting
    if (sort === 'name') {
      query = order === 'asc' ? query.orderBy(suppliers.name) : query.orderBy(desc(suppliers.name));
    } else if (sort === 'createdAt') {
      query = order === 'asc' ? query.orderBy(suppliers.createdAt) : query.orderBy(desc(suppliers.createdAt));
    } else if (sort === 'updatedAt') {
      query = order === 'asc' ? query.orderBy(suppliers.updatedAt) : query.orderBy(desc(suppliers.updatedAt));
    }

    const results = await query.limit(limit).offset(offset);
    return NextResponse.json(results);

  } catch (error) {
    console.error('GET error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}

export async function POST(request: NextRequest) {
  try {
    const requestBody = await request.json();
    const { name, contact } = requestBody;

    // Validate required fields
    if (!name) {
      return NextResponse.json({ 
        error: "Name is required",
        code: "MISSING_REQUIRED_FIELD" 
      }, { status: 400 });
    }

    // Sanitize inputs
    const sanitizedName = name.trim();
    const sanitizedContact = contact ? contact.trim() : null;

    // Validate name is not empty after trimming
    if (!sanitizedName) {
      return NextResponse.json({ 
        error: "Name cannot be empty",
        code: "INVALID_FIELD_VALUE" 
      }, { status: 400 });
    }

    const newSupplier = await db.insert(suppliers)
      .values({
        name: sanitizedName,
        contact: sanitizedContact,
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString()
      })
      .returning();

    return NextResponse.json(newSupplier[0], { status: 201 });

  } catch (error) {
    console.error('POST error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}

export async function PUT(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');

    if (!id || isNaN(parseInt(id))) {
      return NextResponse.json({ 
        error: "Valid ID is required",
        code: "INVALID_ID" 
      }, { status: 400 });
    }

    const requestBody = await request.json();
    const { name, contact } = requestBody;

    // Check if supplier exists
    const existingSupplier = await db.select()
      .from(suppliers)
      .where(eq(suppliers.id, parseInt(id)))
      .limit(1);

    if (existingSupplier.length === 0) {
      return NextResponse.json({ 
        error: 'Supplier not found' 
      }, { status: 404 });
    }

    // Prepare updates object
    const updates: any = {
      updatedAt: new Date().toISOString()
    };

    // Validate and add name if provided
    if (name !== undefined) {
      const sanitizedName = name.trim();
      if (!sanitizedName) {
        return NextResponse.json({ 
          error: "Name cannot be empty",
          code: "INVALID_FIELD_VALUE" 
        }, { status: 400 });
      }
      updates.name = sanitizedName;
    }

    // Add contact if provided
    if (contact !== undefined) {
      updates.contact = contact ? contact.trim() : null;
    }

    const updatedSupplier = await db.update(suppliers)
      .set(updates)
      .where(eq(suppliers.id, parseInt(id)))
      .returning();

    return NextResponse.json(updatedSupplier[0]);

  } catch (error) {
    console.error('PUT error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}

export async function DELETE(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');

    if (!id || isNaN(parseInt(id))) {
      return NextResponse.json({ 
        error: "Valid ID is required",
        code: "INVALID_ID" 
      }, { status: 400 });
    }

    // Check if supplier exists
    const existingSupplier = await db.select()
      .from(suppliers)
      .where(eq(suppliers.id, parseInt(id)))
      .limit(1);

    if (existingSupplier.length === 0) {
      return NextResponse.json({ 
        error: 'Supplier not found' 
      }, { status: 404 });
    }

    const deletedSupplier = await db.delete(suppliers)
      .where(eq(suppliers.id, parseInt(id)))
      .returning();

    return NextResponse.json({
      message: 'Supplier deleted successfully',
      deletedSupplier: deletedSupplier[0]
    });

  } catch (error) {
    console.error('DELETE error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}