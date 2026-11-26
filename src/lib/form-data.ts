export type FormField = {
  key: string;
  label: string;
  type: string;
  required?: boolean;
  options?: string[];
};

function parseJson(raw: string): unknown {
  try {
    return JSON.parse(raw);
  } catch {
    return null;
  }
}

export function readFormFields(raw: string): FormField[] {
  const fields = parseJson(raw);
  if (!Array.isArray(fields)) return [];
  return fields.filter((field): field is FormField => Boolean(field)
    && typeof field.key === "string"
    && typeof field.label === "string"
    && typeof field.type === "string"
    && (field.options === undefined || Array.isArray(field.options)));
}

export function readFormAnswers(raw: string): Record<string, string> {
  const answers = parseJson(raw);
  if (!answers || typeof answers !== "object" || Array.isArray(answers)) return {};
  return Object.fromEntries(Object.entries(answers).filter((entry) => typeof entry[1] === "string"));
}
