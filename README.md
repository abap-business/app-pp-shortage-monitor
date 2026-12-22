# Component Shortages

**[Open the browser demo](https://abap-business.github.io/app-pp-shortage-monitor/)** · No SAP login required.

Allocate available component stock to open order requirements in due-date order and show shortages. One plant, component and unit. Stock is assigned in due-date order. Enter dates as YYYYMMDD and X for a missing-part flag.

Change **Available stock** to `120` and choose **Allocate stock**.
The result starts with **Orders short: 1**. Edit individual source rows or mark
rows to remove. **Example** restores the original inputs. Only use sample data
in the browser. Refreshing clears the page. No postings are made.

## Scope

Use one component, plant and unit. Exclude deleted or finally issued reservations. Allocate nonnegative available stock in date order with order number as a tie breaker. The recorded missing part flag is independent of this scenario. Excludes inbound supply and ATP logic.

## Install with abapGit

Install [abap2UI5](https://github.com/abap2UI5/abap2UI5) and
[abap-pp-shortage-map](https://github.com/abap-business/abap-pp-shortage-map) first.
Install this repository separately. Start `Z2UI5_CL_BUS_SHO` to use the sample.
The library vendors its read contract. No private dependencies are needed.

For SAP data, supply an authorized `zif_bus_sho_reader` implementation and
the exact scope described in the library README. Call `load` before navigation.
The app works with a snapshot of up to 500 rows. Test permissions, scope
and field mapping in your system. The [test](src/z2ui5_cl_bus_sho.clas.testclasses.abap)
uses a memory reader.

```abap
DATA(app) = NEW z2ui5_cl_bus_sho( ).
DATA(error) = app->load( reader = reader scope = scope param = `80` option = `` ).
IF error IS INITIAL.
  client->nav_app_call( app ).
ELSE.
  client->message_box_display( error ).
ENDIF.
```

## Browser build

Use Node.js 22 and Git. Run `npm ci` and `npm run check` at the root.
The site uses the [PDF editor](https://github.com/abap-documents/app-pdf-form-editor)
bootstrap (MIT, see web/LICENSE). OpenUI5 loads from its CDN.
CI runs app unit tests and Chromium checks before deploying from main.

```sh
cd web
npm ci
npm run build
npx playwright install chromium
npm test
npm run serve
```
