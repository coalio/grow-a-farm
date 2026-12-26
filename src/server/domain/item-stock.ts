import { ItemId } from "shared/definitions/items";

export class ItemStock {
  private carried = 0;
  private stored = 0;
  private revision = 0;

  constructor(readonly id: ItemId) {}

  snapshot() {
    return { id: this.id, revision: this.revision, carried: this.carried, stored: this.stored };
  }

  collect(amount: number) {
    if (!(amount > 0 && amount < math.huge && amount % 1 === 0)) return;
    this.carried += amount;
    this.revision++;
    return this.snapshot();
  }

  deposit() {
    if (this.carried === 0) return;
    this.stored += this.carried;
    this.carried = 0;
    this.revision++;
    return this.snapshot();
  }
}
