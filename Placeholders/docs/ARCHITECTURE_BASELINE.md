# Architecture Baseline

**Project:** LibreOffice Placeholder Extension  
**Version:** 1.0  
**Status:** Approved  
**Date:** 2026-12-23  
**Technology:** LibreOffice Basic, UNO API, ScriptForge  
**Target Environment:** LibreOffice 26.2, Ubuntu 26  
**Package Format:** OXT

---

## 1. Purpose

This document defines the target software architecture for the LibreOffice Placeholder Extension.

It translates the requirements from `SPECIFICATION.md` into an architectural structure that can guide implementation, testing, and future maintenance.

The Architecture Baseline establishes:

- architectural layers and their responsibilities;
- module organization;
- dependencies between modules;
- core data models;
- configuration storage and exchange;
- document generation workflow;
- source data access rules;
- placeholder processing responsibilities;
- output document handling;
- error handling principles;
- implementation and verification strategy.

This document supplements the technical specification. It does not replace or override it.

If a conflict is discovered, `SPECIFICATION.md` remains the primary source of functional requirements.

## 2. Architectural Goals

The architecture must satisfy the following goals:

1. **Separation of concerns** — UI, business logic, data access, and document processing must remain separate.
2. **Predictable generation** — document generation must follow a clearly defined sequence.
3. **Data isolation** — each generation run and template must have an independent data context.
4. **Safe document handling** — source documents must never be modified or unintentionally closed.
5. **Reliable configuration storage** — failed configuration saves must not destroy existing configuration.
6. **Extensibility** — the architecture should allow additional data providers in the future.
7. **Maintainability** — modules should have focused responsibilities and minimal dependencies.
8. **Incremental verification** — functionality must be implemented and tested in manageable stages.

## 3. High-Level Architecture

The extension is organized into four logical layers.

### 3.1. UI Layer

Responsible for user interaction:

- configuration manager dialogs;
- template and placeholder editing;
- XML import and export interaction;
- Calc context-menu integration;
- displaying validation results and generation diagnostics.

UI modules must not contain the main business algorithms.

All UI modules must use the `UI_` prefix.

### 3.2. Application / Orchestration Layer

Coordinates application workflows.

Its responsibilities include:

- managing configuration operations;
- coordinating XML import and export;
- controlling document generation;
- coordinating source data retrieval;
- invoking template processors;
- managing output document creation and saving.

This layer connects the UI with domain logic and infrastructure.

### 3.3. Domain / Business Logic Layer

Contains the core rules of the extension:

- configuration validation;
- uniqueness rules;
- snapshot validation;
- value normalization;
- attribute name normalization;
- placeholder parsing;
- generation context construction;
- generation result interpretation.

This layer should not depend on UI dialogs.

### 3.4. Infrastructure Layer

Provides access to external LibreOffice and operating-system resources:

- XML file storage;
- file system operations;
- Calc document access;
- Writer document processing;
- Calc document processing;
- output file management.

Infrastructure implementations must follow the contracts defined by the application and domain layers.

## 4. Target Module Organization

The following is the proposed target module structure. It defines logical responsibilities, not a requirement that every component must be implemented as a separate LibreOffice Basic class.

```text
Placeholders/
│
├── Main.xba
├── Types.xba
├── Helpers.xba
│
├── UI_Helpers.xba
├── UI_ConfigurationManager.xba
├── UI_TemplateEditDialog.xba
├── UI_PlaceholderEditDialog.xba
├── UI_CalcContextMenu.xba
│
├── ConfigurationManager.xba
├── ConfigurationValidator.xba
├── ConfigurationStorage.xba
├── ConfigurationExchange.xba
│
├── GenerationController.xba
├── GenerationSnapshotBuilder.xba
├── PlaceholderContextBuilder.xba
├── ValueNormalizer.xba
├── AttributeNameNormalizer.xba
│
├── CalcSourceProvider.xba
│
├── PlaceholderParser.xba
├── WriterTemplateProcessor.xba
├── CalcTemplateProcessor.xba
│
├── OutputFilenameBuilder.xba
└── OutputManager.xba
```

### 4.1. Core Modules

| Module | Responsibility |
|---|---|
| `Main` | Extension entry points and integration |
| `Types` | Shared data types and their factory functions |
| `Helpers` | General-purpose utilities without business-specific responsibilities |

All shared types must be declared in `Types.xba`.

### 4.2. UI Modules

| Module | Responsibility |
|---|---|
| `UI_Helpers` | Shared UI-related utilities |
| `UI_ConfigurationManager` | Main configuration manager dialog |
| `UI_TemplateEditDialog` | Template configuration editing |
| `UI_PlaceholderEditDialog` | Placeholder entity editing |
| `UI_CalcContextMenu` | Dynamic Calc context-menu integration |

### 4.3. Configuration Modules

| Module | Responsibility |
|---|---|
| `ConfigurationManager` | Add, edit, delete, duplicate, and search configurations |
| `ConfigurationValidator` | Validate configuration fields and uniqueness |
| `ConfigurationStorage` | Load and save user configuration |
| `ConfigurationExchange` | Import and export XML configuration |

### 4.4. Generation Modules

| Module | Responsibility |
|---|---|
| `GenerationController` | Orchestrate the complete generation workflow |
| `GenerationSnapshotBuilder` | Read and validate required values from the current Calc row |
| `PlaceholderContextBuilder` | Retrieve source records and build the generation context |
| `ValueNormalizer` | Normalize values used for record lookup |
| `AttributeNameNormalizer` | Convert source headers into attribute names |

### 4.5. Source Data Module

| Module | Responsibility |
|---|---|
| `CalcSourceProvider` | Open, inspect, search, and read Calc source documents |

The first version uses Calc as its data source.

A future database provider may be introduced without changing the overall generation workflow.

### 4.6. Template Processing Modules

| Module | Responsibility |
|---|---|
| `PlaceholderParser` | Recognize and parse supported placeholder syntax |
| `WriterTemplateProcessor` | Replace placeholders in Writer documents |
| `CalcTemplateProcessor` | Replace placeholders in Calc documents |

Writer and Calc processing must remain separate because their document models and text-handling requirements differ.

### 4.7. Output Modules

| Module | Responsibility |
|---|---|
| `OutputFilenameBuilder` | Resolve filename patterns and sanitize filenames |
| `OutputManager` | Create output directories, save, overwrite, and open generated documents |

## 5. Dependency Rules

The intended dependency direction is:

```text
UI Layer
   |
   v
Application / Orchestration Layer
   |
   +----------------------+
   |                      |
   v                      v
Domain Logic         Infrastructure
                          |
                          v
                  LibreOffice / UNO
```

The following rules apply:

1. UI modules call application-level operations.
2. Application modules coordinate domain logic and infrastructure.
3. Domain logic must not depend on UI modules.
4. Infrastructure modules must not directly control UI workflows.
5. Shared types are defined in `Types.xba`.
6. Modules must not introduce circular dependencies.
7. Global variables must not be used unless there is a clear architectural justification.
8. Business rules must not be duplicated across UI and application modules.

## 6. Core Data Models

### 6.1. Placeholder

A `Placeholder` represents one logical entity used during document generation.

```text
Placeholder
    Name
    ValueColumn
    SrcPath
    SrcRange
```

Field responsibilities:

- `Name` — the placeholder entity name used in the template.
- `ValueColumn` — the lookup key column in the current Calc document.
- `SrcPath` — the path to the Calc source document.
- `SrcRange` — the source sheet and lookup column.

The `Name` field corresponds to the `PlaceholderEntity` concept in the specification.

### 6.2. TemplateConfig

```text
TemplateConfig
    Template
    OutputDirectory
    OutputFilenamePattern
    DisplayName
    Placeholders()
```

Field responsibilities:

- `Template` — the Writer or Calc template path.
- `OutputDirectory` — the output directory.
- `OutputFilenamePattern` — the generated filename pattern.
- `DisplayName` — the Calc context-menu item label.
- `Placeholders()` — the placeholder configuration entries associated with this template.

### 6.3. Result

The shared `Result` structure is used for operation results and error reporting.

```vb
Public Type Result
    Ok As Boolean
    Data As Variant
    HasErrors As Boolean
    Errors() As String
End Type
```

Consistency rules:

- If `Errors()` contains one or more entries, `HasErrors` must be `True`.
- If `Errors()` contains one or more entries, `Ok` must be `False`.
- `Data` contains the operation result.
- `Errors()` contains textual error messages.

### 6.4. GenerationSnapshot

`GenerationSnapshot` is a conceptual data structure containing all required `ValueColumn` values read from the same current row of the Calc document.

It must be created before source documents are searched.

### 6.5. GenerationContext

`GenerationContext` contains the complete data retrieved for each configured placeholder entity.

Each entity context contains all columns from its matched source row, not only the attributes currently referenced by the template.

The context is isolated for each template and generation run.

### 6.6. GenerationResult

`GenerationResult` is a structured result of the generation workflow.

It must represent:

- `Success`;
- `Partial`;
- `Failure`;
- a reference to the generated document, when available;
- unresolved placeholders;
- diagnostic information.

The exact LibreOffice Basic representation must be established during implementation.

## 7. Configuration Architecture

### 7.1. Storage

Configuration is stored in XML and belongs to the current operating-system user.

Configuration must not be embedded in Writer or Calc documents.

The first version uses XML Version 1, parsed and generated with the LibreOffice UNO XML DOM API.

The XML structure maps directly to the shared configuration model:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Configuration Version="1">
  <Templates>
    <TemplateConfig>
      <Template>/path/to/template.ott</Template>
      <OutputDirectory>/path/to/output</OutputDirectory>
      <OutputFilenamePattern>Document {{Order.OrderNumber}}</OutputFilenamePattern>
      <DisplayName>Generate document</DisplayName>
      <Placeholders>
        <Placeholder>
          <Name>Order</Name>
          <ValueColumn>OrderNumber</ValueColumn>
          <SrcPath>/path/to/source.ods</SrcPath>
          <SrcRange>Sheet1.B</SrcRange>
        </Placeholder>
      </Placeholders>
    </TemplateConfig>
  </Templates>
</Configuration>
```

No configuration history or `createdAt` / `updatedAt` fields are introduced in Version 1.

### 7.2. Configuration Rules

The configuration manager must enforce:

- `Template` is required.
- Placeholder entity names are unique within a template, ignoring case and leading/trailing whitespace.
- The unique key is `Template + ValueColumn`.
- `Template` is compared using its normalized full path.
- `ValueColumn` is compared using the specified normalization rules.
- The same `ValueColumn` may be used in different templates.
- Missing source or template files do not cause configuration entries to be deleted or prevent editing.
- Existing configurations must remain available if a save operation fails.

### 7.3. Immediate Configuration Persistence

Configuration editing does not use a working copy or a separate buffer for pending changes.

The workflow for each configuration dialog is:

1. Load the current configuration when needed to display or edit it.
2. Collect changes in the active dialog controls only.
3. When the user clicks `Save`, validate the submitted data, including required fields and uniqueness constraints.
4. Persist the validated change immediately through the Configuration Manager and Storage layer.
5. Report success only after persistence succeeds.

Additional operation rules:

- Add and Edit persist immediately after successful validation.
- Delete and Duplicate persist immediately after confirmation or successful validation, as applicable.
- Import validates the complete imported configuration and immediately replaces the current configuration only when validation succeeds.
- Export creates an external XML file and does not modify the current configuration.
- `Cancel` discards only unsaved changes in the active dialog. It does not roll back previously persisted operations.
- No pending configuration changes are accumulated in memory or in a separate temporary data store.

### 7.4. Storage API

The following operations are expected at the architectural level:

```text
LoadConfiguration()
SaveConfiguration(Configuration)

ImportConfiguration(FilePath)
ExportConfiguration(FilePath)
```

These names describe responsibilities and may be refined to match LibreOffice Basic conventions.

### 7.5. Safe Saving

Configuration saving must use a temporary file followed by replacement of the existing file, using the safest practical mechanism supported by the platform.

A failed save must not destroy the previous valid configuration.

## 8. Document Generation Architecture

### 8.1. Generation Controller

`GenerationController` is the central orchestrator.

Its responsibility is to coordinate the complete generation workflow:

1. Load the selected template configuration.
2. Validate the trigger cell.
3. Build the generation snapshot.
4. Validate all required `ValueColumn` entries.
5. Retrieve source records.
6. Build the generation context.
7. Create the output document from the template.
8. Process placeholders.
9. Build the output filename.
10. Save the generated document.
11. Open or retain the generated document as required.

The controller must distinguish partial results from critical failures.

### 8.2. Conceptual API

```text
Generate(TemplateConfig, CurrentCalcDocument, CurrentCell)
    -> GenerationResult
```

The exact signature may be refined during implementation.

The controller must not contain the low-level algorithms for reading Calc cells, parsing placeholders, or replacing Writer text.

## 9. Snapshot Creation and Validation

`GenerationSnapshotBuilder` reads all configured `ValueColumn` values from the same current row of the Calc document.

The clicked cell identifies the available templates and provides the trigger value, but it is not the only lookup key.

Before opening any source documents:

1. Trim the trigger cell value.
2. Abort immediately if it is empty.
3. Read all required `ValueColumn` values from the current row.
4. Validate that all required columns exist.
5. Abort if any required column is missing.

A missing `ValueColumn` is a critical error.

A missing record in a source document is a separate condition and allows partial generation.

## 10. Source Data Access

### 10.1. CalcSourceProvider

`CalcSourceProvider` is responsible for accessing Calc source documents.

Its responsibilities include:

- locating an already-open source document;
- opening a source document when necessary;
- opening extension-managed sources in Read-only mode;
- accessing sheets and lookup ranges;
- searching for matching records;
- reading the complete matched row;
- releasing documents opened by the extension.

### 10.2. Source Document Lifecycle

The following rules are mandatory:

1. If a source is already open, use its current in-memory content, including unsaved changes.
2. Never close a document opened by the user.
3. If a source is not open, open it in Read-only mode.
4. Close only documents opened by the extension.
5. Never modify or save source documents.

### 10.3. Independent Entity Processing

Each placeholder entity is processed independently.

No shared source cache or session is allowed between entities, even when multiple entities refer to the same source file.

This ensures that each entity follows the same retrieval and lifecycle rules.

### 10.4. Record Matching

The matching behavior is:

| Number of matches | Behavior |
|---|---|
| 0 | Partial generation; leave that entity unresolved and continue |
| 1 | Read the complete row and build the entity context |
| 2 or more | Abort the entire generation with `AmbiguousRecordException` |

The ambiguous-record diagnostic must include:

- entity name;
- source path;
- lookup range;
- search value;
- number of matches.

The search may stop after finding the second match.

A source access or processing error is critical and must abort generation.

## 11. Value and Attribute Normalization

### 11.1. ValueNormalizer

`ValueNormalizer` is responsible for normalizing values used in record lookup.

It must support:

- trimming leading and trailing whitespace;
- preserving internal spaces;
- case-insensitive text comparison;
- numeric and textual numeric reconciliation;
- locale-aware number parsing;
- date and date-time normalization;
- ISO 8601 date representations;
- boolean normalization.

Dates and date-time values must remain distinct. Time is significant.

Numeric comparisons must be exact, without rounding or tolerance.

If parsing is ambiguous or unsuccessful, ordinary text comparison must be used as specified.

### 11.2. AttributeNameNormalizer

`AttributeNameNormalizer` converts source column headers into placeholder attribute names.

Rules:

- remove spaces;
- capitalize the first letter of each word;
- preserve Unicode characters;
- reject headers containing dots or curly braces;
- reject duplicate normalized headers within the same source.

For example:

```text
Order Number  -> OrderNumber
Customer Name -> CustomerName
```

Duplicate normalized headers make the source structure invalid and must abort generation.

## 12. Placeholder Processing

### 12.1. PlaceholderParser

Only the following syntax is supported:

```text
{{Entity.Attribute}}
```

Unsupported constructs include:

- spaces inside placeholders;
- nested placeholders;
- expressions;
- functions;
- operators;
- modifiers;
- default values.

Malformed constructs that resemble placeholders must remain unchanged and be reported as diagnostics.

Arbitrary curly braces that do not resemble placeholders must not be reported.

### 12.2. Missing Attributes

If an attribute does not exist in the generation context:

- leave the placeholder unchanged;
- add a diagnostic entry;
- continue processing.

If an attribute exists but its value is empty, replace the placeholder with an empty string.

These conditions do not abort generation.

### 12.3. WriterTemplateProcessor

The Writer processor handles approved text areas, including:

- ordinary document text;
- tables;
- headers;
- footers;
- other supported text objects.

It must process hidden text areas as required by the specification.

Writer may split a placeholder across multiple `TextPortion` objects.

The processor must detect and replace placeholders even when their characters are split across portions.

Formatting rules:

- preserve surrounding formatting;
- use the formatting of the first character of a placeholder for the replacement;
- apply that formatting to the entire inserted value;
- replace all occurrences in all approved text areas.

### 12.4. CalcTemplateProcessor

The Calc processor handles text cells on all sheets, including hidden sheets, rows, and columns.

Rules:

- process each cell independently;
- replace all occurrences within a cell;
- preserve general cell formatting;
- do not modify formulas;
- do not modify numeric values or dates;
- do not merge adjacent cells;
- do not replace placeholders split across multiple cells.

Preservation of individual rich-text character formatting is not guaranteed.

## 13. Output Document Handling

### 13.1. OutputFilenameBuilder

Responsible for resolving `OutputFilenamePattern` using the complete generation context.

It must:

- support the same placeholder syntax;
- use attributes from all configured entities;
- detect missing records or attributes;
- generate a fallback filename when required;
- replace invalid filename characters with underscores.

The fallback format is:

```text
{TemplateName}_YYYYMMDD_HHMMSS.ext
```

### 13.2. OutputManager

Responsible for:

- creating the output directory and missing parent directories;
- preparing the output document;
- saving the document;
- overwriting an existing output file;
- opening the generated document;
- preserving the generated document if automatic saving fails.

Output format mapping:

| Template | Output |
|---|---|
| Writer `.ott` | Writer `.odt` |
| Writer `.odt` | Writer `.odt` |
| Calc `.ots` | Calc `.ods` |
| Calc `.ods` | Calc `.ods` |

There is no Preview step.

Automatic saving must take place without a Save As dialog.

If saving fails after the output document has been created:

- do not discard the document;
- leave it open and unsaved;
- notify the user;
- allow manual saving.

An existing output file must not be deleted before the new document has been successfully prepared.

## 14. Error Handling

Errors must be classified according to their impact on generation.

### 14.1. Critical Errors

Critical errors abort the entire generation process.

Examples:

- empty trigger cell;
- missing required `ValueColumn`;
- ambiguous source record;
- source unavailable or unreadable;
- source processing failure;
- invalid source header structure;
- another condition that prevents safe generation.

No output document should be created when a critical error occurs before document creation.

Extension-opened source documents must be released during cleanup.

### 14.2. Partial Generation Conditions

These conditions do not abort generation:

- no matching record for an entity;
- missing attribute;
- malformed placeholder-like construct;
- missing data required by the filename pattern.

The generated document must retain unresolved placeholders where applicable.

The user must receive diagnostics describing the partial result.

### 14.3. Result Consistency

Use the shared `Result` structure for ordinary operation results and error reporting.

Use `GenerationResult` for the overall generation outcome.

The exact implementation of exception types and diagnostic structures will be established during implementation.

## 15. Coding Standards

All modules must follow the coding rules defined in `SPECIFICATION.md`.

Mandatory rules:

1. Use `Option Explicit`.
2. Avoid unnecessary global variables.
3. Keep all shared types in `Types.xba`.
4. Provide a factory function for each shared type.
5. Use the `Call` statement when invoking procedures.
6. Use two blank lines between procedures and functions.
7. When a variable is declared and immediately initialized, prefer doing so on the same line where appropriate.
8. Keep procedures focused on a single responsibility.
9. Avoid circular module dependencies.
10. Do not duplicate business rules across modules.

## 16. Incremental Implementation and Verification Strategy

Implementation follows an incremental approach.

Each phase must be verified before proceeding to the next dependent phase.

### Phase 1 — Core Types and Helpers

Implement:

- shared types;
- factory functions;
- Result creation and error handling;
- general helper functions.

Verification:

- type initialization;
- Result consistency;
- helper behavior;
- successful compilation in the target LibreOffice environment.

### Phase 2 — Configuration Foundation

Implement:

- configuration data model;
- validation;
- uniqueness rules;
- XML storage;
- temporary-file saving;
- import and export.

Verification:

- XML round-trip;
- invalid XML handling;
- uniqueness validation;
- failed-save preservation;
- import and export behavior.

### Phase 3 — Configuration UI

Implement:

- configuration manager;
- template editing;
- placeholder editing;
- duplicate and delete operations;
- validation feedback;
- immediate persistence for each configuration-changing operation.

Verification:

- add, edit, duplicate, and delete with immediate persistence;
- validation failures and persistence failures;
- cancel discarding only unsaved changes in the active dialog;
- import replacement and export without modifying current configuration;
- missing-file warnings;
- uniqueness constraints.

### Phase 4 — Snapshot and Source Retrieval

Implement:

- snapshot creation;
- required column validation;
- Calc source provider;
- source lifecycle management;
- record matching;
- full-row reading;
- value normalization;
- attribute name normalization.

Verification:

- same-row snapshot behavior;
- missing column handling;
- zero, one, and multiple matches;
- user-opened source handling;
- extension-opened Read-only source handling;
- source cleanup after errors.

### Phase 5 — Placeholder Processing

Implement:

- placeholder parser;
- Writer processor;
- Calc processor;
- diagnostics for unresolved placeholders.

Verification:

- ordinary placeholders;
- repeated placeholders;
- malformed constructs;
- missing and empty attributes;
- Writer placeholders split across TextPortions;
- Calc hidden sheets and cells;
- preservation of formulas and non-text values.

### Phase 6 — Output and Full Generation

Implement:

- generation controller;
- filename builder;
- output manager;
- automatic saving;
- overwrite behavior;
- opening generated documents;
- partial and critical result handling.

Verification:

- Writer and Calc template formats;
- filename patterns;
- fallback filenames;
- directory creation;
- overwrite behavior;
- save failure recovery;
- end-to-end generation.

### Phase 7 — Integration and Packaging

Implement and verify:

- dynamic Calc context menu;
- extension integration;
- OXT packaging;
- installation and upgrade behavior.

Verification:

- clean installation;
- extension startup;
- menu behavior;
- generation from Calc;
- package contents;
- regression tests.

## 17. Technical Spikes and Open Implementation Details

The following details are not architectural blockers, but must be investigated before or during the relevant implementation phase.

| Topic | Required investigation |
|---|---|
| LibreOffice Basic module structure | Determine the practical module and procedure boundaries |
| Nested data structures | Determine a reliable representation for snapshots and generation contexts |
| XML DOM | Use the LibreOffice UNO XML DOM API to parse and serialize the Version 1 configuration |
| Open document lookup | Establish how to reliably identify an already-open source document |
| Safe file replacement | Verify platform-compatible replacement behavior |
| Writer TextPortion processing | Verify replacement across formatting boundaries |
| Dynamic context menu | Verify the supported UNO integration mechanism |
| GenerationResult | Define a practical Basic-compatible result representation |
| Diagnostics | Define consistent diagnostic categories and messages |

These investigations must not silently change the functional requirements.

Any change to established behavior requires an explicit architectural or specification decision.

## 18. Architectural Decisions

The following decisions are fixed for Version 1:

1. LibreOffice Basic is the implementation language.
2. UNO API and ScriptForge are the primary LibreOffice integration technologies.
3. Configuration is stored in user-scoped XML.
4. XML import and export are included in Version 1.
5. Calc is the first and only source data provider.
6. Writer and Calc templates are supported.
7. Writer and Calc have separate template processors.
8. Generation is coordinated by a central Generation Controller.
9. Each placeholder entity is processed independently.
10. All required lookup values are read from the same current Calc row.
11. A matched source record is read in full.
12. Zero matches allow partial generation.
13. Two or more matches abort generation.
14. Source read errors abort generation.
15. Missing attributes and malformed placeholder constructs do not abort generation.
16. User-opened source documents are never closed or modified.
17. Extension-opened sources are Read-only and closed by the extension.
18. Generated documents are saved automatically.
19. Existing output files are overwritten without confirmation.
20. If automatic saving fails, the generated document remains open and unsaved.

## 19. Acceptance Criteria

The architecture is considered implemented when:

- the module structure reflects the responsibilities defined in this document;
- UI, orchestration, business logic, and infrastructure are separated;
- configuration is stored and exchanged using the defined XML format;
- configuration validation and immediate persistence are implemented without a working-copy mechanism;
- snapshot creation reads all required values from the same Calc row;
- source document lifecycle rules are respected;
- record matching follows the specified zero/one/multiple-match behavior;
- generation contexts contain complete matched rows;
- value and attribute normalization follow the specification;
- Writer and Calc processors satisfy their respective requirements;
- partial and critical errors are handled correctly;
- output naming, saving, overwriting, and recovery are implemented;
- the extension is packaged and tested in LibreOffice 26.2;
- all implemented functionality has been verified through incremental tests.

No functionality should be declared complete solely because its code has been written. Verification in the target LibreOffice environment is required.

## 20. Document Governance

This document is the approved Architecture Baseline for Version 1.

Implementation should follow this baseline and the functional requirements in `SPECIFICATION.md`.

If implementation reveals a limitation or a better architectural approach:

1. describe the issue;
2. explain its impact;
3. propose an alternative;
4. evaluate compatibility with the specification;
5. obtain approval before changing an established architectural decision;
6. update this document when the decision is approved.

**Primary source:** `docs/SPECIFICATION.md`  
**Architecture baseline:** `docs/ARCHITECTURE_BASELINE.md`