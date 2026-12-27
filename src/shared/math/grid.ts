import { FieldDefinition } from "../definitions/farm";

export interface Patch {
  readonly center: Vector3;
  readonly cells: readonly number[];
}

export class Grid {
  readonly width: number;
  readonly depth: number;
  readonly count: number;

  constructor(readonly field: FieldDefinition) {
    const { columns, rows, spacing } = field;
    assert(columns > 0 && columns % 1 === 0 && rows > 0 && rows % 1 === 0 && spacing > 0, "Invalid grid");
    this.width = columns * spacing;
    this.depth = rows * spacing;
    this.count = columns * rows;
  }

  contains(x: number, z: number) {
    return math.abs(x - this.field.x) <= this.width / 2 && math.abs(z - this.field.z) <= this.depth / 2;
  }

  position(index: number) {
    const { columns, rows, spacing, x, z } = this.field;
    return new Vector3(
      x + ((index % columns) - (columns - 1) / 2) * spacing,
      0,
      z + (math.floor(index / columns) - (rows - 1) / 2) * spacing,
    );
  }

  patches(side: number) {
    assert(side >= 1 && side % 1 === 0);
    const { columns, rows } = this.field;
    const result = new Array<Patch>();
    for (let r = 0; r < rows; r += side) {
      for (let c = 0; c < columns; c += side) {
        const cells = new Array<number>();
        for (let y = r; y < math.min(r + side, rows); y++) {
          for (let x = c; x < math.min(c + side, columns); x++) cells.push(y * columns + x);
        }
        const center = this.position(cells[0]).Lerp(this.position(cells[cells.size() - 1]), 0.5);
        result.push({ cells, center });
      }
    }
    return result;
  }
}
