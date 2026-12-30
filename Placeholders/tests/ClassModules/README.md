# LibreOffice Basic Class Module Prototype Tests

These files are an isolated prototype. They do not replace or modify the production
`Placeholders` library and are not registered in its `script.xlb`.

## Loading the test library

1. Open LibreOffice.
2. Open **Tools → Macros → Organize Macros → Basic**.
3. Select **My Macros** (or a disposable test document), create a library named
   `ClassModuleTests`.
4. Import the three class modules and the `ClassModuleTests` standard module from
   this directory. Keep the class module names unchanged.
5. Ensure the library's module registration corresponds to the supplied
   `script.xlb` (the file is included as a reference for the four module entries).
6. Run `ClassModuleTests.RunClassModuleTests`.

The tests cover:
- instantiation and typed properties of `PlaceholderEntity`;
- object arrays held by `TemplateEntity`;
- deep-copy behavior of `TemplateEntity.Clone()`;
- scalar and object values in `Result.Data`;
- `Result.AddError()` state transitions.

A successful run displays **Class module tests passed.** A failed assertion raises a
Basic runtime error identifying the test.

## Verification status

The files have been added to the repository, but they have **not** been executed in
LibreOffice 26.2. Runtime compatibility, especially object-array properties and
Variant object assignment, remains to be verified manually.
