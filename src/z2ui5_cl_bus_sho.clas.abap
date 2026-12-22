CLASS z2ui5_cl_bus_sho DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.
    TYPES: BEGIN OF ty_input,
             aufnr TYPE string,
             bdter TYPE string,
             bdmng TYPE string,
             enmng TYPE string,
             xfehl TYPE string,
             marked TYPE abap_bool,
           END OF ty_input.
    DATA mt_input TYPE STANDARD TABLE OF ty_input WITH EMPTY KEY.
    DATA mt_result TYPE zcl_bus_sho=>ty_items.
    DATA mv_status TYPE string.
    DATA mv_type TYPE string.
    DATA mv_origin TYPE string.
    DATA mv_param TYPE string.
    METHODS load
      IMPORTING reader TYPE REF TO zif_bus_sho_reader scope TYPE string
                param TYPE string option TYPE string OPTIONAL
      RETURNING VALUE(problem) TYPE string.

  PROTECTED SECTION.
    DATA mv_option TYPE string.
    DATA client TYPE REF TO z2ui5_if_client.
    METHODS example.
    METHODS refresh.
    METHODS view_display.
ENDCLASS.

CLASS z2ui5_cl_bus_sho IMPLEMENTATION.
  METHOD load.
    IF reader IS NOT BOUND OR scope IS INITIAL.
      problem = `A reader and scope are required.`.
      RETURN.
    ENDIF.
    reader->read_requirements( EXPORTING iv_scope = scope
      IMPORTING et_rows = DATA(rows) ev_is_error = DATA(failed) ).
    IF failed = abap_true OR lines( rows ) > 500.
      problem = `Read failed or more than 500 rows returned.`.
      RETURN.
    ENDIF.
    CLEAR mt_input.
    DATA input TYPE ty_input.
    LOOP AT rows INTO DATA(row).
      input-aufnr = |{ row-aufnr }|.
      input-bdter = |{ row-bdter DATE = RAW }|.
      input-bdmng = |{ row-bdmng NUMBER = RAW }|.
      input-enmng = |{ row-enmng NUMBER = RAW }|.
      input-xfehl = |{ row-xfehl }|.
      APPEND input TO mt_input.
    ENDLOOP.
    mv_origin = |Snapshot · { scope } · Edits are local to this session|.
    mv_param = param.
    mv_option = option.
    refresh( ).
    IF mv_type = `Error`.
      problem = mv_status.
    ENDIF.
  ENDMETHOD.

  METHOD z2ui5_if_app~main.
    me->client = client.
    IF client->check_on_init( ).
      IF mv_origin IS INITIAL.
        example( ).
      ENDIF.
      refresh( ).
    ELSE.
      CASE client->get_event( ).
        WHEN `EXAMPLE`.
          example( ).
          refresh( ).
        WHEN `RUN`.
          refresh( ).
        WHEN `ADD`.
          IF lines( mt_input ) < 500.
            INSERT INITIAL LINE INTO mt_input INDEX 1.
            CLEAR mt_result.
            mv_status = `Fill in the new first row, then run the analysis.`.
            mv_type = `Information`.
          ELSE.
            mv_status = `The editor supports up to 500 rows.`.
            mv_type = `Warning`.
          ENDIF.
        WHEN `REMOVE`.
          DELETE mt_input WHERE marked = abap_true.
          refresh( ).
      ENDCASE.
    ENDIF.
    view_display( ).
  ENDMETHOD.

  METHOD example.
    mv_origin = `Interactive sample · No SAP connection · No postings`.
    mv_param = `80`.
    mv_option = ``.
    mt_input = VALUE #(
      ( aufnr = `100001` bdter = `20260610` bdmng = `60` enmng = `10` )
      ( aufnr = `100002` bdter = `20260612` bdmng = `50` enmng = `0` xfehl = `X` )
      ( aufnr = `100003` bdter = `20260616` bdmng = `25` enmng = `0` xfehl = `X` )
    ).
  ENDMETHOD.

  METHOD refresh.
    CLEAR mt_result.
    mv_type = `Error`.
    DATA rows TYPE zif_bus_sho_reader=>ty_rows.
    DATA row TYPE zif_bus_sho_reader=>ty_row.
    LOOP AT mt_input INTO DATA(input).
      DATA(index) = sy-tabix.
      row-aufnr = input-aufnr.
      IF strlen( input-bdter ) <> 8 OR input-bdter CN '0123456789'.
        mv_status = |Check Due date in row { index }.|.
        RETURN.
      ENDIF.
      row-bdter = input-bdter.
      FIND REGEX `^[0-9]{1,12}([.][0-9]{1,3})?$` IN input-bdmng.
      IF sy-subrc <> 0.
        mv_status = |Check Required in row { index }.|.
        RETURN.
      ENDIF.
      row-bdmng = input-bdmng.
      FIND REGEX `^[0-9]{1,12}([.][0-9]{1,3})?$` IN input-enmng.
      IF sy-subrc <> 0.
        mv_status = |Check Withdrawn in row { index }.|.
        RETURN.
      ENDIF.
      row-enmng = input-enmng.
      IF strlen( input-xfehl ) > 1.
        mv_status = |Check Flag in row { index }.|.
        RETURN.
      ENDIF.
      row-xfehl = input-xfehl.
      APPEND row TO rows.
    ENDLOOP.
    DATA(result) = zcl_bus_sho=>analyze( input = rows param = mv_param option = mv_option ).
    IF result-error IS NOT INITIAL.
      mv_status = result-error.
      RETURN.
    ENDIF.
    mt_result = result-items.
    mv_status = result-summary.
    mv_type = `Success`.
  ENDMETHOD.

  METHOD view_display.
    DATA view TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA node TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA bar TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA body TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA grid TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA list TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA cell TYPE REF TO z2ui5_cl_ui5_view_builder.

    view = z2ui5_cl_ui5_view_builder=>factory( )->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `xmlns:l` v = `sap.ui.layout`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height` v = `100%` ).
    page = view->ele( `Page`
        )->a( n = `title` v = `Component Shortages`
        )->a( n = `showNavButton` b = client->check_app_prev_stack( )
        )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).
    node = page->ele( `subHeader` ).
    bar = node->ele( `OverflowToolbar` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Example`
        )->a( n = `press` v = client->_event( `EXAMPLE` )
        )->a( n = `icon` v = `sap-icon://education` ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Allocate stock`
        )->a( n = `press` v = client->_event( `RUN` )
        )->a( n = `icon` v = `sap-icon://refresh`
        )->a( n = `type` v = `Emphasized` ).
    body = page->ele( `VBox`
        )->a( n = `class` v = `sapUiResponsiveContentPadding` ).
    body->tag( `Text`
        )->a( n = `text` v = client->_bind( mv_origin )
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    body->tag( `MessageStrip`
        )->a( n = `text` v = client->_bind( mv_status )
        )->a( n = `type` v = client->_bind( mv_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    grid = body->ele( n = `Grid` ns = `l`
        )->a( n = `defaultSpan` v = `XL4 L4 M6 S12`
        )->a( n = `hSpacing` v = `1` ).
    cell = grid->ele( `VBox` ).
    cell->tag( `Label` )->a( n = `text` v = `Available stock` ).
    cell->tag( `Input` )->a( n = `value` v = client->_bind( mv_param )
        )->a( n = `maxLength` v = `100` ).
    list = body->ele( `Table`
        )->a( n = `headerText` v = `Analysis`
        )->a( n = `items` v = client->_bind( mt_result )
        )->a( n = `growing` v = `true`
        )->a( n = `noDataText` v = `No results` ).
    node = list->ele( `columns` ).
    cell = node->ele( `Column` ).
    cell->tag( `Text` )->a( n = `text` v = `Order / date` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text` )->a( n = `text` v = `Open need` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text` )->a( n = `text` v = `Short quantity` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text` )->a( n = `text` v = `Recorded missing part` ).
    node = list->ele( `items` ).
    cell = node->ele( `ColumnListItem` ).
    node = cell->ele( `cells` ).
    node->tag( `Text` )->a( n = `text` v = `{A}` ).
    node->tag( `Text` )->a( n = `text` v = `{B}` ).
    node->tag( `Text` )->a( n = `text` v = `{C}` ).
    node->tag( `Text` )->a( n = `text` v = `{D}` ).
    body->tag( `Text` )->a( n = `text` v = `One plant, component and unit. Stock is assigned in due-date order. Enter dates as YYYYMMDD and X for a missing-part flag.`
        )->a( n = `class` v = `sapUiMediumMarginTop sapUiSmallMarginBottom` ).
    bar = body->ele( `OverflowToolbar` ).
    bar->tag( `Title` )->a( n = `text` v = `Source rows` ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Button` )->a( n = `text` v = `Add row` )->a( n = `press` v = client->_event( `ADD` ) ).
    bar->tag( `Button` )->a( n = `text` v = `Remove marked` )->a( n = `press` v = client->_event( `REMOVE` ) ).
    list = body->ele( `Table`
        )->a( n = `items` v = client->_bind( mt_input )
        )->a( n = `growing` v = `true`
        )->a( n = `noDataText` v = `No source rows` ).
    node = list->ele( `columns` ).
    cell = node->ele( `Column` ).
    cell->tag( `Text` )->a( n = `text` v = `Order` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text` )->a( n = `text` v = `Due date` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text` )->a( n = `text` v = `Required` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text` )->a( n = `text` v = `Withdrawn` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Desktop`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text` )->a( n = `text` v = `Flag` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Desktop`
        )->a( n = `demandPopin` v = `true`
        )->a( n = `width` v = `5rem` ).
    cell->tag( `Text` )->a( n = `text` v = `Mark` ).
    node = list->ele( `items` ).
    cell = node->ele( `ColumnListItem` ).
    node = cell->ele( `cells` ).
    node->tag( `Input` )->a( n = `value` v = `{AUFNR}` ).
    node->tag( `Input` )->a( n = `value` v = `{BDTER}` ).
    node->tag( `Input` )->a( n = `value` v = `{BDMNG}` ).
    node->tag( `Input` )->a( n = `value` v = `{ENMNG}` ).
    node->tag( `Input` )->a( n = `value` v = `{XFEHL}` ).
    node->tag( `CheckBox` )->a( n = `selected` v = `{MARKED}` ).
    client->view_display( view->stringify( ) ).
  ENDMETHOD.
ENDCLASS.
