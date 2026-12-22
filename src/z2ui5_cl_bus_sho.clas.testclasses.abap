CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_bus_sho DEFINITION LOCAL FRIENDS ltcl_app.
CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS edit FOR TESTING.
    METHODS load FOR TESTING.
ENDCLASS.
CLASS ltcl_app IMPLEMENTATION.
  METHOD edit.
    DATA(app) = NEW z2ui5_cl_bus_sho( ).
    app->example( ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_status exp = `Orders short: 2*` ).
    app->mv_param = `120`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_status exp = `Orders short: 1*` ).
    CLEAR app->mv_param.
    app->refresh( ).
    cl_abap_unit_assert=>assert_initial( app->mt_result ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_type exp = `Error` ).
  ENDMETHOD.
  METHOD load.
    DATA(app) = NEW z2ui5_cl_bus_sho( ).
    DATA reader TYPE REF TO zcl_bus_sho_memory.
    DATA row TYPE zif_bus_sho_reader=>ty_row.
    CREATE OBJECT reader.
    reader->scope = 'EXAMPLE'.
    CLEAR row.
    row-aufnr = '100001'.
    row-bdter = '20260610'.
    row-bdmng = '60'.
    row-enmng = '10'.
    APPEND row TO reader->rows.
    CLEAR row.
    row-aufnr = '100002'.
    row-bdter = '20260612'.
    row-bdmng = '50'.
    row-enmng = '0'.
    row-xfehl = 'X'.
    APPEND row TO reader->rows.
    CLEAR row.
    row-aufnr = '100003'.
    row-bdter = '20260616'.
    row-bdmng = '25'.
    row-enmng = '0'.
    row-xfehl = 'X'.
    APPEND row TO reader->rows.
    DATA(error) = app->load( reader = reader scope = `EXAMPLE` param = `80` option = `` ).
    cl_abap_unit_assert=>assert_initial( error ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_status exp = `Orders short: 2*` ).
    error = app->load( reader = reader scope = `WRONG` param = `80` option = `` ).
    cl_abap_unit_assert=>assert_not_initial( error ).
  ENDMETHOD.
ENDCLASS.
