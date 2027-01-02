## 0.1.2

- Use the shared table names and sheet view conversion from cad_model, keeping DXF header settings for sheet viewports.

## 0.1.1

- Read DXF tags as a stream and write ASCII bytes directly, reducing temporary allocations when opening and saving drawings.
- Point the source and issue tracker links to the public DartCAD repository.

## 0.1.0

Initial public release of cad_dxf for DXF interchange.

Read ASCII or binary DXF and write AutoCAD 2000 DXF. Use `encodeDxf` for file bytes or `writeDxf` for text. Inspect diagnostics for skipped objects.
