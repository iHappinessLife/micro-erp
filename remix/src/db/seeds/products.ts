import { db } from '@/db';
import { products } from '@/db/schema';

async function main() {
    const sampleProducts = [
        {
            name: 'iPhone 15 Pro',
            description: 'Latest flagship smartphone with A17 Pro chip, titanium design, and advanced camera system featuring 3x telephoto zoom.',
            price: 899.99,
            stockQuantity: 18,
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
        },
        {
            name: 'MacBook Pro 14-inch',
            description: 'Professional laptop with M3 Pro chip, 16GB unified memory, 512GB SSD, and stunning Liquid Retina XDR display.',
            price: 1399.99,
            stockQuantity: 7,
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
        },
        {
            name: 'Clean Code: A Handbook of Agile Software Craftsmanship',
            description: 'Essential programming book by Robert C. Martin covering best practices, principles, and techniques for writing maintainable code.',
            price: 64.99,
            stockQuantity: 42,
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
        },
        {
            name: 'Herman Miller Aeron Ergonomic Office Chair',
            description: 'Premium ergonomic office chair with breathable mesh design, adjustable lumbar support, and 12-year warranty.',
            price: 245.00,
            stockQuantity: 11,
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
        },
        {
            name: 'Breville Bambino Plus Espresso Machine',
            description: 'Compact espresso machine with automatic milk frother, 3-second heat-up time, and professional-quality extraction.',
            price: 129.95,
            stockQuantity: 16,
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
        }
    ];

    await db.insert(products).values(sampleProducts);
    
    console.log('✅ Products seeder completed successfully');
}

main().catch((error) => {
    console.error('❌ Seeder failed:', error);
});