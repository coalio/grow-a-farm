import { Assert, Test } from "@rbxts/lunit";
import { CropField } from "server/domain/farming/crop-field";
import { FieldRegistry } from "server/services/farming/field-registry";
import { FieldDefinition } from "shared/definitions/farm";
import { fields } from "shared/definitions/layout";
import { Grid } from "shared/math/grid";

const west: FieldDefinition = {
  id: "west", crop: "wheat", x: -6, z: 0, columns: 2, rows: 2, spacing: 3,
  gateWidth: 4, pathLength: 3, storage: { x: -2, z: 4, size: 2 },
};
const east: FieldDefinition = { ...west, id: "east", x: 6, storage: { ...west.storage, x: 2 } };
const westCenter = new Vector3(-6, 2, 0);
const eastCenter = new Vector3(6, 2, 0);

class FarmingTests {
  @Test
  sixPlayersCanFarmIndependently() {
    const layout = new Array<FieldDefinition>();
    const starter = fields[0];
    for (const x of [-64, 0, 64]) {
      for (const z of [-28, 28]) {
        layout.push({
          ...starter, id: `field${layout.size()}`, x, z,
          storage: { ...starter.storage, x: x + starter.storage.x - starter.x, z: z + starter.storage.z - starter.z },
        });
      }
    }
    const registry = new FieldRegistry(layout);
    const sessions = layout.map((field, user) => registry.assign(user, field.id));
    const start = new Vector3(0, 2, 0);
    sessions.forEach((owner, user) => {
      const field = layout[user];
      const center = new Vector3(field.x, 2, field.z);
      for (let step = 1; step <= 10; step++) owner.sample(start.Lerp(center, step / 10), step * 0.5);
      Assert.true(owner.snapshot().carried > 0);
    });
    const first = layout[0];
    const center = new Vector3(first.x, 2, first.z);
    const pad = new Vector3(first.storage.x, 2, first.storage.z);
    for (let step = 1; step <= 4; step++) sessions[0].sample(center.Lerp(pad, step / 4), 5 + step * 0.5);
    Assert.true(sessions[0].snapshot().stored > 0);
    for (let user = 1; user < sessions.size(); user++) {
      Assert.equal(sessions[user].snapshot().stored, 0);
      Assert.true(sessions[user].snapshot().carried > 0);
    }
  }

  @Test
  fieldLocalClaimsAndDeadlines() {
    const registry = new FieldRegistry([west, east]);
    const a = registry.assign(1, "west");
    const b = registry.assign(2, "east");
    const c = registry.assign(3, "west");
    Assert.deepEqual(a.sample(westCenter, 1)?.cells, [0, 1, 2, 3]);
    Assert.undefined(c.sample(westCenter, 1));
    Assert.deepEqual(b.sample(eastCenter, 2)?.cells, [0, 1, 2, 3]);
    const ready = new Array<string>();
    registry.regrow(20.999, (id) => ready.push(id));
    Assert.equal(ready.size(), 0);
    registry.regrow(21, (id) => ready.push(id));
    Assert.deepEqual(ready, ["west", "west", "west", "west"]);
    Assert.undefined(b.sample(eastCenter, 21));
    Assert.equal(c.sample(westCenter, 21)?.carried, 4);
    Assert.equal(a.snapshot().carried, 4);
    registry.regrow(22, (id) => ready.push(id));
    Assert.equal(ready.size(), 8);
  }

  @Test
  anotherFieldAndPadAreIneligibleEvenWithinTravelBudget() {
    const registry = new FieldRegistry([west, east]);
    const owner = registry.assign(1, "west");
    Assert.undefined(owner.sample(eastCenter, 1));
    Assert.equal(registry.assign(2, "east").sample(eastCenter, 1)?.carried, 4);
    Assert.undefined(owner.sample(new Vector3(0, 2, 0), 2));
    Assert.equal(owner.sample(westCenter, 3)?.carried, 4);
    Assert.undefined(owner.sample(new Vector3(0, 2, 0), 4));
    Assert.undefined(owner.sample(new Vector3(2, 2, 4), 5));
    Assert.equal(owner.snapshot().carried, 4);
    const deposit = owner.sample(new Vector3(-2, 2, 4), 6);
    Assert.equal(deposit?.stored, 4);
    Assert.equal(deposit?.carried, 0);
    Assert.undefined(owner.sample(new Vector3(-2, 2, 4), 7));
  }

  @Test
  assignmentSurvivesRespawnAndEndsOnLeave() {
    const registry = new FieldRegistry([west, east]);
    const owner = registry.assign(1, "west");
    owner.sample(westCenter, 1);
    owner.respawn();
    Assert.equal(registry.assign(1, "west").snapshot().carried, 4);
    Assert.throws(() => registry.assign(1, "east"), "already assigned");
    registry.release(1);
    Assert.equal(registry.assign(1, "east").snapshot().carried, 0);
    Assert.throws(() => registry.assign(2, "unknown"), "Unknown field");
    Assert.throws(() => new FieldRegistry([west, west]), "Duplicate field");
  }

  @Test
  movementAndCooldownAreServerDecisions() {
    const session = new FieldRegistry(fields).assign(1, fields[0].id);
    Assert.undefined(session.sample(new Vector3(-19, 2, 0), 0));
    Assert.undefined(session.sample(new Vector3(0 / 0, 2, 0), 0.1));
    Assert.undefined(session.sample(new Vector3(-19, 99, 0), 0.2));
    session.sample(new Vector3(-13, 2, 0), 1);
    Assert.notUndefined(session.sample(new Vector3(-19, 2, 0), 2));
    Assert.undefined(session.sample(new Vector3(-23, 2, 0), 2.1));
    Assert.notUndefined(session.sample(new Vector3(-23, 2, 0), 2.4));
  }

  @Test
  partialPatchesAndRadiusUseActualDimensions() {
    const layout = { ...east, columns: 5, rows: 4, spacing: 2 };
    const grid = new Grid(layout);
    const regions = grid.patches(3);
    Assert.equal(regions.size(), 4);
    const visited = new Set<number>();
    for (const patch of regions) {
      for (const index of patch.cells) {
        Assert.false(visited.has(index));
        visited.add(index);
      }
    }
    Assert.equal(visited.size(), 20);
    Assert.equal(grid.position(0), new Vector3(2, 0, -3));
    Assert.equal(grid.position(19), new Vector3(10, 0, 3));
    Assert.deepEqual(new CropField(layout).reap(2, -3, 2, 1), [0, 1, 5]);
  }
}

export = FarmingTests;
