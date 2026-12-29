import { Stock } from "shared/contracts/harvest";

// Each update contains complete totals. Coalescing loses intermediate actions,
// but the newest valid replacement still restores the correct quantities.
export class StockMirror {
  private current?: Stock;

  stored() {
    return this.current?.stored;
  }

  accept(stock: Stock) {
    const previous = this.current;
    if (previous && stock.revision <= previous.revision) return;
    this.current = stock;
    return { contiguous: previous !== undefined && stock.revision === previous.revision + 1 };
  }
}
