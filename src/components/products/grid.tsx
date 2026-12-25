import { Product } from '@/lib/types';
import { ProductCard } from './card';
import { useTranslations } from 'next-intl';

interface ProductGridProps {
  products: Product[];
  loading?: boolean;
  emptyStateKey?: 'empty' | 'emptyBusiness' | 'emptyCategory';
}

export function ProductGrid({
  products,
  loading = false,
  emptyStateKey = 'empty',
}: ProductGridProps) {
  const t = useTranslations('products');

  if (loading) {
    return (
      <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4 sm:gap-6">
        {Array.from({ length: 8 }).map((_, index) => (
          <div key={index} className="animate-pulse">
            <div className="aspect-3/4 bg-gray-200 rounded-md"></div>
            <div className="mt-4">
              <div className="h-5 bg-gray-200 rounded w-3/4"></div>
              <div className="mt-2 flex items-center justify-between gap-2">
                <div className="h-5 bg-gray-200 rounded w-1/3"></div>
                <div className="h-5 bg-gray-200 rounded w-1/4"></div>
              </div>
            </div>
          </div>
        ))}
      </div>
    );
  }

  if (products.length === 0) {
    return (
      <div className="flex justify-center items-center w-full py-12 sm:py-16 md:py-20">
        <h2 className="text-lg sm:text-xl font-medium text-foreground text-center">
          {t(`${emptyStateKey}.title`)}
        </h2>
      </div>
    );
  }

  return (
    <div className="grid grid-cols-1 gap-x-4 gap-y-8 sm:grid-cols-2 sm:gap-x-6 sm:gap-y-10 lg:grid-cols-4">
      {products.map((product, index) => (
        <ProductCard key={product.id} product={product} isFirst={index === 0} />
      ))}
    </div>
  );
}
