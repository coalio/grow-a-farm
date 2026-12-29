import { Assert, Test } from "@rbxts/lunit";
import { ItemStock } from "server/domain/inventory/item-stock";

class InventoryTests {
  @Test
  rejectInvalidCollections() {
    const bag = new ItemStock("wheat");
    for (const amount of [0, -1, 1.5, math.huge, 0 / 0]) Assert.undefined(bag.collect(amount));
    Assert.equal(bag.snapshot().revision, 0);
  }

  @Test
  depositConservesEveryItemOnce() {
    const bag = new ItemStock("wheat");
    bag.collect(100000);
    bag.collect(3);
    Assert.deepEqual(bag.deposit(), { id: "wheat", carried: 0, stored: 100003, revision: 3 });
    Assert.undefined(bag.deposit());
    Assert.equal(bag.snapshot().revision, 3);
  }
}

export = InventoryTests;
