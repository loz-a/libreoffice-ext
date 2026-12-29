You are my senior engineering partner for the development of the LibreOffice extension project.

# LibreOffice Extension Technical Specification

**GitHub repository:** https://github.com/loz-a/libreoffice-ext.git  
**Version:** 1.0  
**Environment:** LibreOffice 26.2, Ubuntu 26  
**Language:** LibreOffice Basic  
**Packaging:** `.oxt`

## 1. Project Purpose

Develop a lightweight LibreOffice extension in `.oxt` format that allows users to:

- configure placeholders in Writer and Calc templates;
- retrieve data from external sources;
- build a data context for each template;
- generate target Writer or Calc documents based on templates.

## 2. Technology Environment

- **Platform:** LibreOffice 26.2.
- **Development operating system:** Ubuntu 26.
- **Language:** LibreOffice Basic.
- **APIs and libraries:** UNO API, ScriptForge.
- **Delivery:** LibreOffice `.oxt` extension.

## 3. Core Concepts

### 3.1. PlaceholderEntity

A logical entity, for example `Замовлення` (Order), `Покупець` (Customer), or `Підтримка` (Support). It is used in placeholders:

- `{{Замовлення.НомерЗамовлення}}`
- `{{Замовлення.Дата}}`
- `{{Підтримка.НомерТелефону}}`

The entity name is not the attribute name. Attributes are obtained from the column headers of the matched source row.

### 3.2. Attribute Name Normalization

When generating an attribute name, remove spaces and capitalize the first letter of each word, preserving Ukrainian and other Unicode letters.

Examples: `Номер замовлення` → `НомерЗамовлення`; `Номер телефону` → `НомерТелефону`.

### 3.3. Template, ValueColumn, Src, Range

- **Template** — the path to a Writer template (`.odt`, `.ott`) or a Calc template (`.ots`, `.ods`).
- **ValueColumn** — the name of a column in the source Calc document from which generation is launched. The value in this column in the current row is the lookup key in the data source.
- **Src** — the record source; this is a Calc document.
- **Range** — the sheet and lookup column, for example `Sheet1.B`. This is the lookup column.

The first row in a Calc source contains headers; subsequent rows contain data.

## 4. Configuration

### 4.1. Storage and Data Model

- Configuration is stored in XML, specific to the current OS user (`user` scope).
- Do not embed configuration in documents.
- XML import and export are included in the first version.
- Do not maintain change history; do not add `createdAt` or `updatedAt`.

Base model:

`PlaceholderEntity` corresponds to the `Name` field in the `Placeholder` entity.

`Placeholder` contains the following data:

- `Name` — the substitution name (`PlaceholderEntity`).
- `ValueColumn` — the name of the column in the Calc document from which generation is launched; this column is used as the lookup key in the data source.
- `SrcPath` — the document used as the data source.
- `SrcRange` — the column in which the lookup is performed in the data source.

`TemplateConfig` contains the following data:

- `Template` — the path to the template file.
- `OutputDirectory` — the path to the directory where generated documents are saved.
- `OutputFilenamePattern` — the pattern used to generate the name of the output file.
- `DisplayName` — the name of the context-menu item that triggers document generation from the current template.
- `Placeholders()` — an array of placeholders.

```text
Placeholder
    Name
    ValueColumn
    SrcPath
    SrcRange

TemplateConfig
    Template
    OutputDirectory
    OutputFilenamePattern
    DisplayName
    Placeholders()
```

XML representation:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Configuration Version="1">
  <Templates>
    <TemplateConfig>
      <Template>/path/to/orders.ott</Template>
      <OutputDirectory>/path/to/generated/orders</OutputDirectory>
      <OutputFilenamePattern>Замовлення {{Замовлення.НомерЗамовлення}}</OutputFilenamePattern>
      <DisplayName>Згенерувати замовлення</DisplayName>
      <Placeholders>
        <Placeholder>
          <Name>Замовлення</Name>
          <ValueColumn>НомерЗамовлення</ValueColumn>
          <SrcPath>/path/to/orders.ods</SrcPath>
          <SrcRange>Sheet1.B</SrcRange>
        </Placeholder>
        <Placeholder>
          <Name>Покупець</Name>
          <ValueColumn>ПІБ</ValueColumn>
          <SrcPath>/path/to/clients.ods</SrcPath>
          <SrcRange>Sheet1.C</SrcRange>
        </Placeholder>
      </Placeholders>
    </TemplateConfig>
    <TemplateConfig>
      <Template>/path/to/invoice.ott</Template>
      <OutputDirectory>/path/to/generated/invoices</OutputDirectory>
      <OutputFilenamePattern>Накладна {{Накладна.НомерНакладної}}</OutputFilenamePattern>
      <DisplayName>Згенерувати накладну</DisplayName>
      <Placeholders>
        <Placeholder>
          <Name>Накладна</Name>
          <ValueColumn>НомерНакладної</ValueColumn>
          <SrcPath>/path/to/invoices.ods</SrcPath>
          <SrcRange>Sheet1.B</SrcRange>
        </Placeholder>
        <Placeholder>
          <Name>Покупець</Name>
          <ValueColumn>ПІБ</ValueColumn>
          <SrcPath>/path/to/clients.ods</SrcPath>
          <SrcRange>Sheet1.C</SrcRange>
        </Placeholder>
      </Placeholders>
    </TemplateConfig>
  </Templates>
</Configuration>
```

The structure may be extended while preserving versioning.

### 4.2. Configuration Rules

- `Template` is required.
- `PlaceholderEntity` must be unique within a `Template`.
- A template may contain multiple `PlaceholderEntity` entries, each with its own `ValueColumn`, `Src`, and `Range`.
- The unique key is `Template + ValueColumn` across the entire configuration. Exact duplicates are prohibited.
- The same `ValueColumn` may be used in different templates.
- Renaming a `PlaceholderEntity` does not automatically update placeholders in the template.
- Missing `Src` or `Template` files do not cause an entry to be deleted or prevent editing; display a warning.
- If a `PlaceholderEntity` with a particular `ValueColumn` already exists in a template, another `PlaceholderEntity` using that same `ValueColumn` cannot be created.
- If two or more headers in the same source have identical names after normalization, consider the source structure invalid and abort generation with an explanatory message.
- Comparison rules:
  - `Name` — compare case-insensitively, trimming leading and trailing whitespace.
  - `ValueColumn` — compare after normalization as described in section 5.4.
  - `Template` — compare using the normalized full path.

### 4.3. Editing and Saving

- Configuration changes are persisted immediately when the user clicks `Save` in any configuration dialog.
- Before persistence, validate the submitted data, including required fields and uniqueness constraints.
- Do not maintain a working copy or accumulate pending configuration changes in memory or in a separate temporary data store.
- `Cancel` closes the current dialog and discards only the changes that have not yet been saved from that dialog. It does not undo changes persisted by earlier operations.
- Add and Edit operations persist their changes immediately after successful validation.
- Delete and Duplicate operations persist their changes immediately after confirmation or successful validation, as applicable.
- Import validates the complete imported configuration and, if valid, immediately replaces the current configuration. If validation or persistence fails, retain the existing configuration.
- Export creates an external XML file and does not modify the current configuration.
- Persist changes through a temporary file followed by replacement of the existing file, using an atomic replacement when supported.
- If persistence fails, the previous configuration file must remain intact.

### 4.4. Configuration Manager

Main table: `PlaceholderEntity`, `Template`, `ValueColumn`, `Src`, `Range`, and, if necessary, availability status.

Actions: Add, Edit, Delete, Duplicate, Import XML, Export XML, Validate.

When the manager is opened, check the availability of `Src` and `Template`. Statuses: `Available`, `Missing`, `Not verified`. Missing files do not prevent editing.

### 4.5. Add/Edit

The user:

1. Selects a `Template` in a dialog. A table appears with the `Name`, `ValueColumn`, `Src`, and `Range` fields.
2. When the Add button is clicked, a dialog for adding an entry appears, with `Name`, `ValueColumn`, `Src`, and `Range` fields to fill in. When an entry is selected and Edit is clicked, or the entry is double-clicked, an editing dialog appears with the `ValueColumn`, `Src`, and `Range` fields prefilled. `Name` must not be editable.
3. Enters or edits the data.
4. Clicks Save.

`ValueColumn` can be selected from a list of headers in the source Calc document or entered manually. The technical `Range` value does not need to be entered manually; it is selected through the UI.

## 5. Starting Generation

Sequence:

1. Determine the template and the current row.
2. Create and validate `GenerationSnapshot`.
3. Retrieve records from all sources.
4. Build `GenerationContext`.
5. Create a new document based on the template.
6. Replace the placeholders.
7. Save and open the result.

### 5.1. Context Menu

In the source Calc document, the user right-clicks a cell in a column corresponding to one of the configured `ValueColumn` entries.

The context menu displays each available template as a separate item, for example `Generate confirmation` and `Generate invoice`.

The clicked cell only determines which templates are available. It is not the only lookup key.

### 5.2. Trigger Cell

Trim the value of the clicked cell using `Trim`. If the result is empty or contains only whitespace, abort the operation immediately, display a message, do not open any sources, and do not create a document.

### 5.3. GenerationSnapshot

After a template is selected, load all `PlaceholderEntity` configurations associated with it. At the beginning of generation, read the values of **all** required `ValueColumn` entries from the same current row of the source Calc document, not just the clicked column.

Example:

```text
GenerationSnapshot = {
  "НомерЗамовлення": 1002,
  "ПІБПокупця": "Олена Коваль",
  "АдресаДоставки": "Львів, вул. Шевченка, 10"
}
```

### 5.4. Column Validation

Before searching the sources, check that all required `ValueColumn` entries exist in the source document. If at least one is missing, abort generation, display a list of missing columns, do not open the sources, and do not create a document.

A missing column in the source document is a critical error. A missing corresponding record in a data source is a separate situation that allows partial generation.

Column validation is performed as follows: convert all characters to lowercase. If there is more than one space between words, replace the spaces with a single space. Trim leading and trailing spaces. `Номер замовлення`, `Номер Замовлення`, and `номер замовлення` are considered equivalent.

## 6. Retrieving Data

### 6.1. Independent Entity Processing

Each `PlaceholderEntity` is processed independently: its value is retrieved from the Snapshot using its `ValueColumn`, after which a lookup is performed in its `Src` and `Range`.

Each entity opens its source independently. Do not use a shared cache/session between entities, even if they refer to the same file.

### 6.2. Src Lifecycle

- If `Src` is already open in LibreOffice, use the existing document and its current in-memory content, including unsaved changes.
- Do not close documents opened by the user.
- If `Src` is not open, the extension opens it in **Read-only** mode.
- Close only the sources opened by the extension itself.
- Do not modify or save source documents.

### 6.3. Reading a Record

In Calc, the first row contains headers and subsequent rows contain data. After finding a match, read **the entire row and all its columns**, not only the attributes currently used by the template.

### 6.4. Number of Matches

| Result | Behavior |
|---|---|
| 0 matches | Do not abort generation. Leave the placeholders for this entity unresolved, continue processing other entities; the result is partial. |
| 1 match | Success; read the entire row and build the entity context. |
| More than 1 | `AmbiguousRecordException`; abort the entire generation. Do not select the first record or merge records. |

For an ambiguous lookup, the error must include the entity, source, `Range`, search value, and number of matches. The search may stop after the second match.

### 6.5. Src Read Error

If the source is unavailable, corrupted, or an error occurs while opening, reading, or processing it:

- abort the entire generation;
- notify the user of the source and the reason;
- do not create the output document;
- close sources opened by the extension;
- do not close documents opened by the user;
- do not save sources.

This is not the same as `0 matches`: a missing record allows partial generation, whereas a source read error does not.

## 7. Search Value Normalization

### 7.1. General Rules

- Apply `Trim` to values from the source document and `Src`.
- Preserve internal spaces.
- Compare text case-insensitively.
- When necessary, use a text representation to reconcile a Calc numeric value with text.

### 7.2. Dates and Date-Time Values

Use the LibreOffice locale and support ISO 8601. Treat dates and date-time values as different; time is significant. If date parsing fails, perform an ordinary text comparison.

Examples:

- `18.12.2026` and `2026-12-18` — match.
- `18.12.2026 10:00` and `2026-12-18 10:00` — match.
- `18.12.2026 10:00` and `2026-12-18 11:00` — do not match.
- `18.12.2026` and `2026-12-18 00:00` — do not match.

### 7.3. Numbers

- Normalize numeric values regardless of their display format.
- Parse textual numbers using the LibreOffice locale.
- Compare exactly, without rounding or tolerance.
- `1000`, `1000.00`, and `1000,00` match if they represent the same number under the locale.
- Interpret ambiguous values, such as `1,000`, according to the locale; if unambiguous parsing is not possible, compare them as text.

### 7.4. Boolean Values

Normalize:

- `TRUE`, `Так`, `1` → `True`
- `FALSE`, `Ні`, `0` → `False`

Case does not matter. Compare other text as ordinary text.

### 7.5. Empty Values

- An empty trigger cell prevents generation.
- Empty/whitespace-only values in the `Src` lookup column are ignored.
- An empty attribute value in a matched record is allowed and replaces the placeholder with an empty string.

## 8. GenerationContext

Create an independent context for each matched entity, containing all columns from its row. The overall context is built for the selected template.

```text
GenerationContext = {
  "Замовлення": {
    "НомерЗамовлення": 1002,
    "Дата": "18.12.2026",
    "Сума": 1500
  },
  "Покупець": {
    "ПІБПокупця": "Олена Коваль",
    "Email": "olena@example.com"
  }
}
```

The context is isolated for each template and each generation run. Entities with the same names in different templates must not conflict.

## 9. General Placeholder Rules

Only the strict `{{Entity.Attribute}}` syntax is supported:

- no spaces inside;
- no nested placeholders;
- no expressions, functions, operators, modifiers, or default values.

If an attribute is missing from the context, leave the placeholder unchanged, continue processing, and add a diagnostic entry. If the attribute exists but its value is empty, replace the placeholder with an empty string.

Constructs that resemble placeholders but are malformed must be left unchanged and added to diagnostics. Do not report arbitrary curly braces that do not resemble a placeholder. Such issues do not interrupt generation.

Do not track successful replacement statistics. If there are no issues, the Template Processor must not display an additional message.

## 10. Writer Template Processor

In Writer, process the document's text areas: ordinary text, tables, headers and footers, and other approved text objects.

Process all approved text areas, including hidden ones.

Writer may split a placeholder into multiple `TextPortion` objects because of different formatting. The algorithm must detect a placeholder even when it is split in this way and replace it in its entirety.

Formatting:

- preserve the formatting of the surrounding text;
- use the formatting of the first character of the placeholder for the entire inserted value;
- if parts of a placeholder have different formatting, the formatting of the first character takes precedence;
- replace all occurrences in all approved text areas.

## 11. Calc Template Processor

- Process text cells on all sheets, including hidden sheets, rows, and columns.
- Process each cell independently as a single text string.
- Replace all occurrences of placeholders in a cell.
- Preserve the cell's general formatting; preserving Rich Text formatting of individual characters is not guaranteed.
- Do not modify formulas, numeric values, or dates.
- Do not merge adjacent cells.
- Do not replace a placeholder split across multiple cells.

## 12. Output File Name and Directory

### 12.1. Settings

For each template, the user specifies:

- `OutputDirectory`;
- `OutputFilenamePattern`.

There is no separate output document format parameter.

### 12.2. OutputFilenamePattern

It uses the same `{{Entity.Attribute}}` syntax and the entire `GenerationContext`, including attributes from different entities.

Example:

`{{Замовлення.НомерЗамовлення}}_{{Покупець.ПІБПокупця}}.ods`

Validate the syntax when editing/saving the configuration. Check for the actual presence of attributes in the sources.

### 12.3. Fallback File Name

If the required record or attribute for `OutputFilenamePattern` is missing:

- do not generate a partial file name;
- use a fallback file name;
- notify the user.

Format:

`{TemplateName}_YYYYMMDD_HHMMSS.ext`

Example: `Підтвердження_20261218_183045.odt`.

### 12.4. File Name Sanitization

Automatically replace invalid characters with `_`. Take portable restrictions into account, including Windows-invalid characters `\\ / : * ? " < > |` and NUL. If the name is empty or invalid after normalization, apply safe handling and notify the user.

### 12.5. Directory and Overwriting

- If `OutputDirectory` does not exist, create it along with its parent directories.
- If the directory cannot be created, report an error.
- If the file already exists, overwrite it without confirmation.
- Do not delete the previous file before the new document has been successfully prepared.
- Perform replacement as safely as possible.
- If the file is locked or permissions are insufficient, report an error.

## 13. Document Format and Saving

| Template | Output format |
|---|---|
| Writer `.odt` | Writer `.odt` |
| Writer `.ott` | Writer `.odt` |
| Calc `.ods` | Calc `.ods` |
| Calc `.ots` | Calc `.ods` |

- Save automatically to `OutputDirectory`, without a Save As dialog.
- Automatically open the output document after saving.
- There is no Preview step.
- If automatic saving fails after the document has been created, leave it open and unsaved, notify the user, and allow manual Save As.
- Do not lose the created document because of a saving error.

## 14. Partial Generation and Critical Errors

If a record is not found for an entity, or there are missing attributes/malformed constructs:

- create the document;
- leave unresolved placeholders unchanged;
- notify the user about partial generation and the issues;
- open the document for manual correction.

The user can correct the configuration and run generation again, or fill in the placeholders manually.

Generation must be aborted in the following cases:

- the trigger cell is empty;
- a required `ValueColumn` is missing from the source document;
- more than one match is found in the source (`AmbiguousRecordException`);
- an error occurs while opening, reading, or processing `Src`;
- another critical error prevents the document from being generated safely.

`0 matches` is not a critical error.

## 15. Architecture

### Layers

Separate UI modules, which are intended to display data (dialogs, forms, tables), from data modules (saving, retrieval, search) and orchestration modules. Orchestration modules receive commands from the UI Layer, invoke the data modules, and run the extension's business logic (placeholder lookup, data substitution, and document generation).

### Generation Controller

Orchestrates the process: loading the template configuration, creating and validating the Snapshot, retrieving data, building the context, processing the template, generating the file name, saving, and opening the document.

### Configuration Manager

Adds, edits, and deletes placeholder configurations; searches for placeholders by `Template` and `ValueColumn`; validates fields, uniqueness, and file availability.

### Configuration Exchange

Loads/saves XML and imports/exports configuration.

### Source Data Provider

An abstraction for accessing data sources. The first implementation is `CalcSourceProvider`; a possible future implementation is `DatabaseSourceProvider` for SQLite, etc.

### Placeholder Context Builder

Retrieves keys from the Snapshot, searches for records, normalizes values, handles the number of matches, normalizes headers, and builds contexts.

### Template Processor

Separate implementations: `WriterTemplateProcessor` and `CalcTemplateProcessor`.

### UI

Separate from business logic and data access. It does not contain the main search, normalization, or substitution algorithms. All UI modules start with the `UI_` prefix.

### GenerationResult

Provide a structured result with `Success`, `Partial`, and `Failure` statuses, a document reference/object, a list of unresolved placeholders, and diagnostics. Define the exact structure during implementation.

The central business operation is conceptually `Generate(Template)`. Its signature may be refined to pass the Snapshot, context, and generation parameters.

## 16. Coding Rules

- Do not use global variables unless explicitly requested.
- For error handling, use the [Result structure] contained in the `Types.xba` module. If the `Errors()` field is a non-empty array, `HasErrors` must be `True` and `Ok` must be `False`. `Ok` cannot be `True` if `Errors` is a non-empty array. `HasErrors` cannot be `False` if `Errors` is a non-empty array. The `Data` field contains the data returned as the result of a function or procedure. `Errors` is an array containing text error messages.

  ```vb
  Public Type Result
      Ok As Boolean
      Data As Variant
      HasErrors As Boolean
      Errors() As String
  End Type
  ```

  The `Result` type may either be returned from a function or passed to a procedure by reference: `Call myProc(ByVal vArg, ByRef rResult)`.

- All types must be located in the `Types.xba` file. If a type exists, it must have a factory for initializing that type. For example:

  ```vb
  Public Type MyType
      Name As String
      Template As String
  End Type

  Public Function CreateMyType(ByVal sName As String, ByVal sTemplate As String) As MyType
      Dim oItem As Placeholder
      oItem.Name = sName
      oItem.Template = sTemplate
      CreateMyType = oItem
  End Function
  ```

- Before proposing changes, check the files attached in Knowledge.
- Avoid unnecessary line breaks.
- If a variable needs to be declared and assigned a value immediately, do it on the same line.

  Examples:

  ```vb
  Dim aItems() As Placeholder : aItems = oLoadResult.Data
  Dim n As Long : n = -1
  ```

- When calling a procedure, use the `Call` statement. Example:

  ```vb
  Call MyProcedure(Argument1, Argument2)
  ```

- Add two line breaks between procedures and functions.

## 17. Fixed Rules for Version 1

1. The data source for the first version is Calc.
2. Templates are Writer `.ott`, `.odt` and Calc `.ots`, `.ods`.
3. Only `{{Entity.Attribute}}` placeholders are supported. Dots and curly braces are prohibited in placeholder names (`Placeholder`); a dot is used only as the separator between the entity and attribute, and curly braces delimit the entire placeholder.
4. The presence of a dot or curly brace in a column name used to form an attribute reference causes an error while processing the source.
5. After a match is found, the entire source row is read.
6. All required `ValueColumn` values are taken from the same row of the source document.
7. The context is isolated for each template.
8. Zero matches allow partial generation.
9. Two or more matches abort generation.
10. An error while reading `Src` aborts generation.
11. A missing attribute or malformed placeholder does not abort generation.
12. An empty value of a found attribute replaces the placeholder with an empty string.
13. Automatic saving takes place without Save As.
14. An existing output file is overwritten without confirmation.
15. If automatic saving fails, the document remains open for manual saving.
16. Sources opened by the user are not closed or modified.
17. Sources opened by the extension are opened as Read-only and closed by the extension.
18. XML import and export are included in the first version.

## 18. Details to Be Clarified During Implementation

These questions do not block design:

- the exact structure of LibreOffice Basic modules and classes;
- the format of diagnostic messages and logging;
- safe replacement of output files with regard to the platform;
- file name and path length limits;
- the exact mechanism for finding an already-open `Src` among LibreOffice documents;
- the exact structure of `GenerationResult` and exception types.

## 19. Response Format

- Get straight to the point, without introductory phrases or compliments.
- If my idea contains an architectural mistake or risk, point it out directly and suggest a better alternative.
- When providing code, return a complete, ready-to-use function or module unless I explicitly ask for only a fragment.
- If information from a file that is not available in Knowledge is required for an accurate answer, do not invent its contents; explicitly ask me to provide that file.
