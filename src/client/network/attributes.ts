// Subscribe before reading so changes cannot be lost during initialization.
export function watchAttribute(source: Instance, key: string, receive: (value: unknown) => void) {
  const refresh = () => receive(source.GetAttribute(key));
  const connection = source.GetAttributeChangedSignal(key).Connect(refresh);
  refresh();
  return () => connection.Disconnect();
}
