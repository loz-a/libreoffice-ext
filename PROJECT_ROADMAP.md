# Project Roadmap

**Project:** LibreOffice Placeholder Extension  
**Roadmap version:** 1.0  
**Last reviewed:** 2026-12-29  
**Target environment:** LibreOffice 26.2 on Ubuntu 26  
**Implementation:** LibreOffice Basic, UNO API, ScriptForge  
**Distribution:** LibreOffice `.oxt` extension

## 1. Purpose

This roadmap describes the planned implementation and verification sequence for Version 1 of the LibreOffice Placeholder Extension.

The roadmap follows the functional requirements in [`docs/SPECIFICATION.md`](Placeholders/docs/SPECIFICATION.md) and the approved architecture in [`docs/ARCHITECTURE_BASELINE.md`](Placeholders/docs/ARCHITECTURE_BASELINE.md). Those documents remain the authoritative sources for detailed requirements and architectural decisions.

The roadmap is a progress and planning document. It does not introduce new product requirements or replace the specification.

## 2. Version 1 Scope

Version 1 is intended to provide:

- Configuration of placeholders for Writer and Calc templates.
- User-scoped XML configuration storage, including XML import and export.
- Calc as the source data provider.
- Snapshot creation from the active Calc row.
- Independent retrieval of records for each configured placeholder entity.
- Placeholder replacement in Writer and Calc documents.
- Automatic output naming, saving, and opening of generated documents.
- Dynamic generation commands in the Calc context menu.
- Packaging, installation, and upgrade support as an `.oxt` extension.

The detailed behavior, edge cases, and fixed Version 1 rules are defined in the specification.

## 3. Current Project Status

Status below is a snapshot as of 2026-12-29. “Implemented” means code or documentation has been produced; it does not mean runtime acceptance has been achieved.

| Area | Status | Notes |
|---|---|---|
| Phase 1 — Core Types and Helpers | Complete and merged | Shared types, factories, Result handling, and common helpers were merged into `main`. |
| Phase 2 — Configuration Foundation | In progress | XML storage and configuration-manager migration are being developed on `refactor/phase-2-xml-foundation`. LibreOffice runtime verification and phase acceptance remain outstanding. |
| Immediate configuration persistence | Approved; documentation PR pending | The approved behavior replaces the earlier Working Copy approach. See PR #4. |
| Phase 3 — Configuration UI | Not accepted | Main and edit dialog migrations have been started in the Phase 2 branch. The complete UI scope and its acceptance tests remain outstanding. |
| Phase 4 — Snapshot and Source Retrieval | Not started | Depends on an accepted configuration foundation. |
| Phase 5 — Placeholder Processing | Not started | Depends on source retrieval and context construction. |
| Phase 6 — Output and Full Generation | Not started | Depends on snapshot, retrieval, and placeholder processing. |
| Phase 7 — Integration and Packaging | Not started | Final integration, packaging, installation, and regression verification. |

No phase should be considered complete solely because its code has been written. Verification in the target LibreOffice 26.2 environment is required.

## 4. Implementation Phases

### Phase 1 — Core Types and Helpers

**Goal:** Establish shared data structures and common helper functions.

**Scope:**
- Shared types in `Types.xba`.
- Factory functions for shared types.
- Result creation and error handling.
- General-purpose helper functions.

**Acceptance / verification:**
- Type initialization behaves as expected.
- Result state remains consistent with its errors.
- Helper functions pass their behavior checks.
- Modules compile in the target LibreOffice environment.

**Current status:** Complete and merged.

### Phase 2 — Configuration Foundation

**Goal:** Provide a reliable XML-based configuration persistence layer and configuration-management operations.

**Scope:**
- Configuration data model based on `Placeholder` and `TemplateConfig`.
- Required-field and uniqueness validation in the Configuration Manager layer.
- XML Version 1 parsing and serialization through the LibreOffice UNO XML DOM API.
- User-scoped configuration storage.
- Safe persistence through a temporary file and replacement of the existing file.
- XML import and export.
- Preservation of the existing configuration when validation or persistence fails.

**Acceptance / verification:**
- XML save/load round-trip.
- Correct handling of missing, malformed, unsupported-version, and structurally invalid XML.
- Required-field and uniqueness validation.
- Import replaces the current configuration only after complete validation and successful persistence.
- Export does not modify the current configuration.
- A failed save leaves the previous valid configuration intact.
- Successful execution and error paths are tested in LibreOffice 26.2.

**Current status:** In progress. Static implementation work is present on `refactor/phase-2-xml-foundation`; runtime verification and formal acceptance are still required.

### Phase 3 — Configuration UI

**Goal:** Complete the user interface for managing template and placeholder configuration.

**Scope:**
- Configuration manager.
- Template selection and editing.
- Placeholder add and edit dialogs.
- Duplicate and delete operations.
- Validation and missing-file feedback.
- XML import and export actions.
- Immediate persistence for every configuration-changing operation.

**Persistence behavior:**
- Add and Edit persist immediately after successful validation.
- Delete persists immediately after confirmation.
- Duplicate persists immediately after successful validation.
- Import validates the complete imported configuration and replaces the current configuration only when validation and persistence succeed.
- Export creates an external XML file and does not modify the current configuration.
- Cancel discards only unsaved changes in the active dialog; it does not undo earlier persisted operations.
- No Working Copy or pending configuration buffer is maintained.

**Acceptance / verification:**
- Add, Edit, Duplicate, and Delete persist correctly.
- Validation and persistence failures are reported without corrupting stored configuration.
- Cancel discards only changes that have not yet been saved.
- Import replacement and export behavior follow the rules above.
- Missing template/source files are reported without preventing configuration editing.
- Uniqueness constraints are consistently enforced.
- Dialog workflows are tested in LibreOffice 26.2.

**Current status:** Not accepted. Initial main-dialog and edit-dialog migration work exists in the Phase 2 branch; remaining scope and verification are outstanding.

### Phase 4 — Snapshot and Source Retrieval

**Goal:** Read the required lookup values from the active Calc row and retrieve matching records from configured Calc sources.

**Scope:**
- Generation snapshot creation.
- Validation of all required `ValueColumn` entries.
- Calc source provider.
- Detection and reuse of already-open source documents.
- Read-only opening and lifecycle management for extension-opened sources.
- Independent processing of each placeholder entity.
- Record matching and complete matched-row reading.
- Value normalization and attribute-name normalization.

**Acceptance / verification:**
- All lookup values are read from the same current row.
- Missing required columns abort generation before source documents are opened.
- Zero matches produce an unresolved entity and allow partial generation.
- One match reads the complete row.
- Multiple matches abort generation as ambiguous.
- User-opened sources remain open and unmodified.
- Extension-opened sources are Read-only and are closed by the extension.
- Source documents are correctly released after success and error paths.
- Text, number, date/date-time, and Boolean normalization follow the specification.

### Phase 5 — Placeholder Processing

**Goal:** Parse supported placeholders and replace them in Writer and Calc templates.

**Scope:**
- Strict `{{Entity.Attribute}}` placeholder parser.
- Diagnostics for malformed constructs and missing attributes.
- Writer template processor.
- Calc template processor.

**Acceptance / verification:**
- Ordinary and repeated placeholders are replaced.
- Missing attributes remain unchanged and are reported.
- Existing attributes with empty values are replaced with an empty string.
- Malformed placeholder-like constructs remain unchanged and are diagnosed.
- Writer placeholders split across `TextPortion` boundaries are detected and replaced.
- Writer processing covers all approved text areas, including tables, headers, footers, and hidden areas.
- Calc processing covers text cells on all sheets, including hidden sheets.
- Formulas, numeric values, dates, and general cell formatting are preserved as specified.

### Phase 6 — Output and Full Generation

**Goal:** Orchestrate the complete generation workflow and safely produce output documents.

**Scope:**
- Generation Controller.
- Generation result and diagnostics.
- Output filename builder.
- Output directory creation.
- Writer/Calc output format handling.
- Automatic saving, overwrite behavior, and opening generated documents.
- Partial-generation and critical-error handling.

**Acceptance / verification:**
- Writer and Calc template formats produce the specified output formats.
- Filename patterns resolve against the complete generation context.
- Fallback filenames are used when required.
- Invalid filename characters are sanitized.
- Missing output directories are created when possible.
- Existing output files are overwritten according to the specification.
- A save failure does not discard the generated document; it remains open for manual saving.
- Partial and critical results are handled correctly.
- End-to-end generation scenarios pass in LibreOffice 26.2.

### Phase 7 — Integration and Packaging

**Goal:** Integrate generation into the Calc workflow and deliver an installable extension.

**Scope:**
- Dynamic Calc context menu.
- Integration of configuration and generation workflows.
- OXT packaging.
- Installation and upgrade behavior.
- Final regression verification.

**Acceptance / verification:**
- Clean installation succeeds.
- Extension starts and registers its functionality correctly.
- Context-menu entries reflect available templates and the selected cell context.
- Generation can be initiated from Calc.
- OXT contents and paths are correct.
- Upgrade behavior is verified.
- Regression tests pass in the target LibreOffice environment.

## 5. Cross-Phase Technical Investigations

The following implementation details must be investigated in the relevant phase without silently changing established requirements:

- Reliable lookup of already-open LibreOffice documents.
- Basic-compatible representations for nested snapshots and generation contexts.
- Safe file replacement behavior on the target platform.
- Writer replacement across formatting boundaries.
- Practical representation of `GenerationResult`.
- Consistent diagnostic categories and messages.
- Supported UNO mechanism for the dynamic Calc context menu.

Any change to an approved architectural decision requires explicit discussion and approval, followed by updates to the specification and architecture baseline.

## 6. Delivery Gates

A phase is ready to be closed only when:

1. Its implementation scope is complete.
2. Relevant code follows the project's coding rules.
3. Static checks and dependency checks have been performed.
4. Required functional tests have been executed.
5. Runtime behavior has been verified in LibreOffice 26.2 where applicable.
6. Known limitations and unverified behavior are documented.
7. The result has passed code review and has been merged through the agreed Git workflow.

A phase must not be marked complete merely because a pull request has been created or merged; required verification must also pass.

## 7. Out of Scope for Version 1

The roadmap does not schedule functionality that is not part of the approved Version 1 specification. In particular, a database source provider such as SQLite is described as a possible future extension point, not as a Version 1 delivery requirement.

## 8. Document Maintenance

Update this roadmap when a phase changes status, an approved scope decision changes, or acceptance criteria are completed.

Keep this document at the repository root as the high-level project progress overview. Detailed requirements and architectural decisions remain in:

- [Technical Specification](Placeholders/docs/SPECIFICATION.md)
- [Architecture Baseline](Placeholders/docs/ARCHITECTURE_BASELINE.md)
