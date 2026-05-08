import 'dart:io';
import 'package:excel/excel.dart' as excel_pkg;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';

/// 🔹 Helper para manejar descargas de Excel de forma centralizada
class ExcelHelper {
  /// Solicita permisos necesarios según la plataforma y versión de Android
  static Future<bool> solicitarPermisos() async {
    if (!Platform.isAndroid) return true; // iOS no requiere permisos

    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;

      // Android 13+ (API 33+) no requiere permisos para Downloads
      if (androidInfo.version.sdkInt >= 33) {
        debugPrint('✅ Android 13+: Sin permisos necesarios');
        return true;
      }

      // Android 10-12: Solicitar permiso de almacenamiento
      var status = await Permission.storage.status;
      if (!status.isGranted) {
        status = await Permission.storage.request();
      }

      return status.isGranted;
    } catch (e) {
      debugPrint('❌ Error al solicitar permisos: $e');
      return false;
    }
  }

  /// Obtiene la ruta de la carpeta Downloads del dispositivo
  static Future<Directory?> obtenerCarpetaDescargas() async {
    try {
      if (Platform.isAndroid) {
        // 🔹 MEJOR RUTA: Carpeta Downloads accesible desde el administrador de archivos
        final downloadsPath = Directory('/storage/emulated/0/Download');

        if (await downloadsPath.exists()) {
          debugPrint('📂 Ruta Downloads: ${downloadsPath.path}');
          return downloadsPath;
        } else {
          // Fallback a la carpeta de la app
          debugPrint('⚠️ Downloads no encontrada, usando carpeta de app');
          return await getExternalStorageDirectory();
        }
      } else if (Platform.isIOS) {
        // iOS: Carpeta de documentos de la app
        return await getApplicationDocumentsDirectory();
      } else if (Platform.isWindows) {
        // Windows: Carpeta Descargas del usuario
        final documentsPath = await getApplicationDocumentsDirectory();
        final downloadsDir = Directory(
          '${documentsPath.parent.path}\\Downloads',
        );

        if (await downloadsDir.exists()) {
          return downloadsDir;
        }

        return documentsPath;
      } else {
        // Otras plataformas
        return await getApplicationDocumentsDirectory();
      }
    } catch (e) {
      debugPrint('❌ Error al obtener carpeta de descargas: $e');
      return null;
    }
  }

  /// Crea un archivo Excel con los datos de ventas
  static Future<File?> crearExcelVentas(
    List<Map<String, dynamic>> ventas,
    String tipoReporte,
  ) async {
    try {
      var excelFile = excel_pkg.Excel.createExcel();
      excel_pkg.Sheet sheetObject = excelFile['Reporte de Ventas'];

      // 🔹 Encabezados
      final headers = [
        'ID',
        'Folio',
        'Monto',
        'Colaborador',
        'Estado',
        'Cliente',
        'Fecha',
        'Hora',
      ];

      for (var i = 0; i < headers.length; i++) {
        var cell = sheetObject.cell(
          excel_pkg.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.value = excel_pkg.TextCellValue(headers[i]);
        cell.cellStyle = excel_pkg.CellStyle(
          bold: true,
          fontSize: 12,
          backgroundColorHex: excel_pkg.ExcelColor.fromHexString('#FF6B35'),
          fontColorHex: excel_pkg.ExcelColor.white,
        );
      }

      // 🔹 Datos
      for (var i = 0; i < ventas.length; i++) {
        final venta = ventas[i];
        final rowIndex = i + 1;

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 0,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          venta['id'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 1,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          venta['folio'] ?? 'N/A',
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 2,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          '\$${venta['monto']}',
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 3,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          venta['colaborador'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 4,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          venta['estadoQr'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 5,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          venta['cliente'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 6,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          venta['fecha'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 7,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          venta['hora'],
        );
      }

      // 🔹 Resumen
      final resumenRow = ventas.length + 2;
      sheetObject
          .cell(
            excel_pkg.CellIndex.indexByColumnRow(
              columnIndex: 0,
              rowIndex: resumenRow,
            ),
          )
          .value = excel_pkg.TextCellValue(
        'TOTAL VENTAS:',
      );

      sheetObject
          .cell(
            excel_pkg.CellIndex.indexByColumnRow(
              columnIndex: 1,
              rowIndex: resumenRow,
            ),
          )
          .value = excel_pkg.TextCellValue(
        '${ventas.length}',
      );

      sheetObject
          .cell(
            excel_pkg.CellIndex.indexByColumnRow(
              columnIndex: 2,
              rowIndex: resumenRow,
            ),
          )
          .value = excel_pkg.TextCellValue(
        'MONTO TOTAL:',
      );

      final montoTotal = _calcularMontoTotal(ventas);
      sheetObject
          .cell(
            excel_pkg.CellIndex.indexByColumnRow(
              columnIndex: 3,
              rowIndex: resumenRow,
            ),
          )
          .value = excel_pkg.TextCellValue(
        '\$$montoTotal',
      );

      // 🔹 Guardar archivo
      final directory = await obtenerCarpetaDescargas();
      if (directory == null) return null;

      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'Reporte_Ventas_$timestamp.xlsx';
      final filePath = Platform.isWindows
          ? '${directory.path}\\$fileName'
          : '${directory.path}/$fileName';

      final fileBytes = excelFile.encode();
      if (fileBytes == null) return null;

      final file = File(filePath);
      await file.writeAsBytes(fileBytes);

      debugPrint('✅ Excel guardado en: $filePath');
      return file;
    } catch (e) {
      debugPrint('❌ Error al crear Excel de ventas: $e');
      return null;
    }
  }

  /// Crea un archivo Excel con los datos de recompensas
  static Future<File?> crearExcelRecompensas(
    List<Map<String, dynamic>> recompensas,
    String tipoReporte,
  ) async {
    try {
      var excelFile = excel_pkg.Excel.createExcel();
      excel_pkg.Sheet sheetObject = excelFile['Reporte de Recompensas'];

      // 🔹 Encabezados
      final headers = [
        'ID',
        'Producto',
        'Cantidad',
        'Cliente',
        'Otorgado Por',
        'Fecha',
        'Hora',
      ];

      for (var i = 0; i < headers.length; i++) {
        var cell = sheetObject.cell(
          excel_pkg.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.value = excel_pkg.TextCellValue(headers[i]);
        cell.cellStyle = excel_pkg.CellStyle(
          bold: true,
          fontSize: 12,
          backgroundColorHex: excel_pkg.ExcelColor.fromHexString('#FF6B35'),
          fontColorHex: excel_pkg.ExcelColor.white,
        );
      }

      // 🔹 Datos
      for (var i = 0; i < recompensas.length; i++) {
        final recompensa = recompensas[i];
        final rowIndex = i + 1;

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 0,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          recompensa['id'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 1,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          recompensa['nombreProducto'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 2,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          '${recompensa['cantidad']}',
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 3,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          recompensa['nombreCliente'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 4,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          recompensa['nombreEmpleado'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 5,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          recompensa['fecha'],
        );

        sheetObject
            .cell(
              excel_pkg.CellIndex.indexByColumnRow(
                columnIndex: 6,
                rowIndex: rowIndex,
              ),
            )
            .value = excel_pkg.TextCellValue(
          recompensa['hora'],
        );
      }

      // 🔹 Resumen
      final resumenRow = recompensas.length + 2;
      sheetObject
          .cell(
            excel_pkg.CellIndex.indexByColumnRow(
              columnIndex: 0,
              rowIndex: resumenRow,
            ),
          )
          .value = excel_pkg.TextCellValue(
        'TOTAL RECOMPENSAS:',
      );

      sheetObject
          .cell(
            excel_pkg.CellIndex.indexByColumnRow(
              columnIndex: 1,
              rowIndex: resumenRow,
            ),
          )
          .value = excel_pkg.TextCellValue(
        '${recompensas.length}',
      );

      // 🔹 Guardar archivo
      final directory = await obtenerCarpetaDescargas();
      if (directory == null) return null;

      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'Reporte_Recompensas_$timestamp.xlsx';
      final filePath = Platform.isWindows
          ? '${directory.path}\\$fileName'
          : '${directory.path}/$fileName';

      final fileBytes = excelFile.encode();
      if (fileBytes == null) return null;

      final file = File(filePath);
      await file.writeAsBytes(fileBytes);

      debugPrint('✅ Excel guardado en: $filePath');
      return file;
    } catch (e) {
      debugPrint('❌ Error al crear Excel de recompensas: $e');
      return null;
    }
  }

  /// Calcula el monto total de ventas
  static String _calcularMontoTotal(List<Map<String, dynamic>> ventas) {
    double total = 0.0;
    for (var venta in ventas) {
      // ✅ Solo suma Pendientes y Cobrados, ignora Cancelados
      if (venta['estadoQr'] == 'Cancelado') continue;
      try {
        total += double.parse(venta['monto']);
      } catch (e) {
        // Ignorar valores inválidos
      }
    }
    return total.toStringAsFixed(2);
  }
}
