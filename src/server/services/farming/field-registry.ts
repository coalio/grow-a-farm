import { FieldDefinition, FieldId } from "shared/definitions/farm";
import { CropField } from "../../domain/farming/crop-field";
import { HarvestSession } from "./harvest-session";

export class FieldRegistry {
  private readonly fields = new Map<FieldId, CropField>();
  private readonly sessions = new Map<number, HarvestSession>();

  constructor(definitions: readonly FieldDefinition[]) {
    for (const definition of definitions) {
      assert(!this.fields.has(definition.id), `Duplicate field ${definition.id}`);
      this.fields.set(definition.id, new CropField(definition));
    }
  }

  assign(userId: number, fieldId: FieldId) {
    const current = this.sessions.get(userId);
    if (current) {
      assert(current.fieldId === fieldId, "Player already assigned");
      return current;
    }
    const field = this.fields.get(fieldId);
    assert(field, `Unknown field ${fieldId}`);
    const session = new HarvestSession(field);
    this.sessions.set(userId, session);
    return session;
  }

  release(userId: number) {
    this.sessions.delete(userId);
  }

  regrow(now: number, onReady: (id: FieldId, index: number) => void) {
    for (const [, field] of this.fields) field.regrow(now, onReady);
  }
}
