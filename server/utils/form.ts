export const MAX_NAME_LENGTH = 40

export function validateName(value: unknown): { ok: true, name: string } | { ok: false, error: string } {
  const name = typeof value === 'string' ? value.trim() : ''
  if (!name) return { ok: false, error: 'Enter a name.' }
  if (name.length > MAX_NAME_LENGTH) return { ok: false, error: `Use ${MAX_NAME_LENGTH} characters or fewer.` }
  return { ok: true, name }
}
