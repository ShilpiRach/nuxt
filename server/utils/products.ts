export interface Product {
  slug: string
  name: string
  description: string
}

export const products: Product[] = [
  { slug: 'widget-1', name: 'Widget 1', description: 'The first sample product.' },
  { slug: 'widget-2', name: 'Widget 2', description: 'The second sample product.' },
]

export function findProduct(slug: string): Product | undefined {
  return products.find((product) => product.slug === slug)
}
