import { Assert, Test } from "@rbxts/lunit";
import { StockMirror } from "client/state/stock-mirror";
import { cutIndex, cutKey } from "shared/contracts/field";
import { encodeStock, readStock, Stock } from "shared/contracts/harvest";

const empty: Stock = { action: "snapshot", revision: 0, carried: 0, stored: 0, cells: [] };

class ReplicationTests {
  @Test
  validatesSchemaAndFieldLocalBounds() {
    Assert.equal(encodeStock(empty), "0,0,0,snapshot");
    Assert.deepEqual(readStock(encodeStock(empty), 4), empty);
    for (const bad of [false, {}, 1, "1,2", "1,-1,3,harvest", "0,0.2,1,harvest", "0,1,0,harvest",
      "1,nan,1,harvest", "1,0,4", "1,4,0,unknown", "1,0,4,deposit,9", "0,0,0,snapshot,1", string.rep("1", 257)]) {
      Assert.undefined(readStock(bad, 144));
    }
    Assert.undefined(readStock("2,1,0,harvest,4", 4));
    Assert.deepEqual(readStock("2,1,0,harvest,4", 5)?.cells, [4]);
    Assert.equal(cutIndex(cutKey(3), 4), 3);
    for (const key of ["Cut4", "Cut-1", "Cut1.5", "Cut00", "Bad2", "FieldId"]) Assert.undefined(cutIndex(key, 4));
  }

  @Test
  preservesTotalsWhenHintsExceedTheWireBudget() {
    const cells = new Array<number>();
    for (let i = 0; i < 144; i++) cells.push(i);
    const message = encodeStock({ ...empty, revision: 1, action: "harvest", carried: 144, cells });
    Assert.equal(message, "1,144,0,harvest");
    Assert.equal(readStock(message, 144)?.carried, 144);
  }

  @Test
  replacementsHandleDuplicatesGapsAndColdJoin() {
    const mirror = new StockMirror();
    Assert.undefined(mirror.stored());
    Assert.false(mirror.accept(empty)?.contiguous);
    Assert.undefined(mirror.accept(empty));
    Assert.true(mirror.accept({ ...empty, revision: 1, carried: 2, action: "harvest" })?.contiguous);
    Assert.false(mirror.accept({ ...empty, revision: 4, stored: 9, action: "deposit" })?.contiguous);
    Assert.undefined(mirror.accept({ ...empty, revision: 2 }));
    Assert.equal(mirror.stored(), 9);
    Assert.false(new StockMirror().accept({ ...empty, revision: 20, stored: 11 })?.contiguous);
  }
}

export = ReplicationTests;
