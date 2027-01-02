/// These start the solids editor with a feature already added. The sizes
/// match SolidModel.add, which converts millimetres to drawing units.
String? immediateSolid(String name) {
  final sizes = switch (name.toUpperCase()) {
    'BOX' || 'WEDGE' || 'WE' => '60 x 40 x 40 mm',
    'CYLINDER' || 'CYL' => 'radius 20 mm, height 40 mm',
    'CONE' => 'base radius 20 mm, top radius 0, height 40 mm',
    'SPHERE' => 'radius 20 mm',
    'TORUS' || 'TOR' => 'radius 20 mm, tube radius 5 mm',
    _ => null,
  };
  return sizes == null
      ? null
      : 'Adds a solid ($sizes) in the 3D editor, without size or position prompts. '
            'Can add to the part being edited. Use change_part for sizes or a new design at a point.';
}

String? agentHelp(String command) =>
    immediateSolid(command) ??
    switch (command) {
      'ARRAY' || 'ARRAYRECT' || 'ARRAYPOLAR' => 'Copies objects in an array. The original selection stays selected for the next command.',
      'TEXT' ||
      'DTEXT' => 'One label per line. Send "" (Enter) after the last line.',
      'FILLETEDGE' || 'CHAMFEREDGE' => 'Rounds or bevels picked solid edges at 2 mm. Pass list_geometry edge ids in geometry and adjust with change_part.',
      'PRESSPULL' || 'PULL' => 'Pull a flat face. Pass one face in geometry and a signed distance in inputs.',
      'SHELL' || 'HOLLOW' => 'Hollow a solid. Pass opening faces in geometry and wall thickness in inputs. Use Closed before thickness for no openings.',
      'THREAD' => 'Fit metric threads to round solid edges or a sheet hole face from list_geometry.',
      '3DCLIP' || 'DVIEW' || 'SECTIONPLANE' => 'Cut a 3D view along one face in geometry with optional offset. Use a 3D view first.',
      'SMFLANGE' || 'SMHEM' || 'SMJOG' || 'SMBEND' =>
        'Apply $command to one sheet edge in geometry with editor defaults.',
      'SMADDEDGE' => 'Extend a flange. Pass one edge in geometry and its existing flange step in inputs.',
      'LAYER' ||
      'LA' => 'Opens the Layers panel. Edit directly with change_layer.',
      'PROPERTIES' ||
      'PROPS' ||
      'MO' ||
      'CH' ||
      'PR' => 'Opens the Properties panel.',
      'SOLIDS' ||
      '3D' => 'Opens the solids editor for the selected part or a new part.',
      'SHEETMETAL' || 'SM' => 'Opens the sheet metal editor.',
      '3DORBIT' || 'ORBIT' || '3DO' || '3DVIEW' => 'Turns the model in 3D.',
      'PLAN' => 'Returns to the 2D plan.',
      'TOP' ||
      'BOTTOM' ||
      'LEFT' ||
      'RIGHT' ||
      'FRONT' ||
      'BACK' ||
      'SWISO' ||
      'SEISO' ||
      'NEISO' ||
      'NWISO' => 'Turns to the $command view and fits the model.',
      'PERSPECTIVE' => 'Toggles perspective in 3D.',
      'NEW' || 'QNEW' || '_new' => 'Starts an empty drawing.',
      'SAVE' ||
      'QSAVE' ||
      '_save' => 'Saves the drawing. Only the person can approve replacement.',
      'OPEN' || '_open' => 'Opens files supplied through choose_file.',
      'RE' ||
      'REA' ||
      'REGEN' ||
      'REGENALL' => 'Rebuilds the display of the drawing.',
      'ASSEMBLY' => 'Open the assembly panel, then run ASSEMBLY with two geometry ids to fit the first part to the second.',
      'NEWWINDOW' => 'Opens a new window.',
      'DISTANTLIGHT' => 'Sets the light direction in the 3D view.',
      'ATTACH' => 'Attach a drawing as a reference.',
      'EXTERNALREFERENCES' => 'Opens the references panel.',
      'VSCURRENT' ||
      'VS' ||
      'SHADEMODE' ||
      'VISUALSTYLES' => 'Choose how solids and their edges are drawn.',
      'PDFATTACH' => 'Choose a PDF to import.',
      'STEPIN' ||
      'IGESIMPORT' ||
      'IGESIN' ||
      'ACISIN' ||
      'SATIMPORT' => 'Import a STEP, IGES or SAT part.',
      'POINTCLOUDATTACH' => 'Choose a scan to attach.',
      'PRINT' => 'Opens print settings.',
      'EPDF' => 'Export the drawing to PDF.',
      'DDSTYLE' => 'Edit text styles.',
      'DST' || 'DDIM' => 'Edit dimension styles.',
      'SAMPLE' => 'Opens the sample drawing.',
      'SAVEAS' => 'Choose a path to save a copy of this drawing.',
      'CLOSE' => 'Close the current drawing tab.',
      'EATTEDIT' || 'DDATTE' => 'Edit the attributes of a block insert.',
      'DDEDIT' || 'ED' || 'TEXTEDIT' => 'Edit the text of a label.',
      'NEWVIEW' => 'Opens another view of this drawing.',
      _ => null,
    };
