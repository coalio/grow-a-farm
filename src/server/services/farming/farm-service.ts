import { Service } from "@flamework/core";
import { fields } from "shared/definitions/layout";
import { FieldRegistry } from "./field-registry";

@Service()
export class FarmService {
  readonly layout = fields;
  private readonly registry = new FieldRegistry(this.layout);

  join(userId: number) {
    // Everyone shares the starter field. Assignment policy lives here alone.
    return this.registry.assign(userId, this.layout[0].id);
  }

  leave(userId: number) {
    this.registry.release(userId);
  }

  regrow(now: number, onReady: (id: string, index: number) => void) {
    this.registry.regrow(now, onReady);
  }
}
