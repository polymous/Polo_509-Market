import { readFileSync } from 'node:fs';

// The app shows this same file, so there is one place to change a price.
const { products, sizes } = JSON.parse(
  readFileSync(new URL('../assets/data/products.json', import.meta.url), 'utf8'),
);

export const findProduct = (id) => products.find((product) => product.id === id);
export const hasSize = (product, size) => sizes[product.category].includes(size);
