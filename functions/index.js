// 🔹 Importaciones principales (una sola vez)
const functions = require("firebase-functions");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onCall } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const { v4: uuidv4 } = require("uuid");

admin.initializeApp();

// ✅ Retorna la hora real del servidor
exports.obtenerFechaServidor = onCall((request) => {
  return { timestamp: Date.now() };
});

// ✅ Genera QR, venta y timestamps en el servidor
exports.generarQR = onCall(async (request) => {
  const authUid = request.auth?.uid;
  if (!authUid) {
    throw new functions.https.HttpsError('unauthenticated', 'Usuario no autenticado');
  }

  const { points, folio, isAdmin } = request.data;

  if (!points || points <= 0) {
    throw new functions.https.HttpsError('invalid-argument', 'El monto debe ser mayor a 0');
  }

  if (!isAdmin && (!folio || folio.toString().length < 4)) {
    throw new functions.https.HttpsError('invalid-argument', 'El folio debe tener al menos 4 dígitos');
  }

  const db = admin.database();
  const ahora = new Date();
  const timestamp = ahora.getTime();
  const sixMonthsMs = 1000 * 60 * 60 * 24 * 30 * 6;
  const expirationDate = timestamp + sixMonthsMs;

  const id = uuidv4();
  const ventaId = uuidv4();
  const qrJson = `{"id":"${id}","points":${points}}`;

  const updates = {};

  updates[`qrs/${id}`] = {
    points,
    used: false,
    timestamp,
    expirationDate,
    generatedBy: authUid,
  };

  updates[`ventas/${ventaId}`] = {
    idColaborador: authUid,
    montoVenta: points,
    folio: !isAdmin ? folio : '',
    qrId: id,
    fechaHora: ahora.toISOString(),
  };

  await db.ref().update(updates);

  return { success: true, qrJson, id };
});

// ✅ Escanea QR de puntos — todo en el servidor
exports.escanearQR = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new functions.https.HttpsError('unauthenticated', 'Usuario no autenticado');
  }

  const { qrId, points } = request.data;
  if (!qrId || points == null) {
    throw new functions.https.HttpsError('invalid-argument', 'Datos del QR incompletos');
  }

  const db = admin.database();
  const now = Date.now();

  const qrSnap = await db.ref(`qrs/${qrId}`).once('value');
  if (!qrSnap.exists()) {
    throw new functions.https.HttpsError('not-found', 'QR no encontrado');
  }

  const qrData = qrSnap.val();
  const used = qrData.used ?? false;
  const cancelado = qrData.cancelado ?? false;
  const expiration = qrData.expirationDate ?? 0;

  if (cancelado) {
    throw new functions.https.HttpsError('failed-precondition', 'Este QR fue cancelado y no es válido');
  }
  if (used) {
    throw new functions.https.HttpsError('already-exists', 'Este QR ya fue utilizado');
  }
  if (now > expiration) {
    throw new functions.https.HttpsError('failed-precondition', 'Este QR ya expiró y no puede generar puntos');
  }

  const currentPointsSnap = await db.ref(`users/${uid}/puntos`).once('value');
  const currentPoints = parseInt(currentPointsSnap.val()) || 0;
  const nuevoTotal = currentPoints + points;

  const updates = {};
  updates[`users/${uid}/puntos`] = nuevoTotal;
  updates[`qrs/${qrId}/used`] = true;
  updates[`qrs/${qrId}/idCliente`] = uid;
  updates[`user_qrs/${uid}/${qrId}`] = {
    points,
    vencido: false,
    expirationDate: expiration,
    timestampObtenido: now,
  };

  await db.ref().update(updates);

  return { success: true, puntos: points, nuevoTotal };
});

// ✅ Canjea cupón validando expiración en el servidor
exports.canjearCupon = onCall(async (request) => {
  const authUid = request.auth?.uid;
  if (!authUid) {
    throw new functions.https.HttpsError('unauthenticated', 'Usuario no autenticado');
  }

  const { uidUsuario, rewardId, nombreProducto, cantidad } = request.data;

  if (!uidUsuario || !rewardId || !nombreProducto) {
    throw new functions.https.HttpsError('invalid-argument', 'Datos incompletos');
  }

  const db = admin.database();
  const ahora = new Date();

  // ✅ Ahora lee de user_rewards/{uidUsuario}/{rewardId}
  const rewardSnap = await db.ref(`user_rewards/${uidUsuario}/${rewardId}`).once('value');
  if (!rewardSnap.exists()) {
    throw new functions.https.HttpsError('not-found', 'Recompensa no encontrada');
  }

  const reward = rewardSnap.val();

  if (reward.estado !== 'pendiente') {
    throw new functions.https.HttpsError('already-exists', 'Este cupón ya fue reclamado');
  }

  const fechaGeneracionStr = reward.fechaGeneracion;
  if (!fechaGeneracionStr) {
    throw new functions.https.HttpsError('invalid-argument', 'Sin fecha de generación');
  }

  const fechaGeneracion = new Date(fechaGeneracionStr);
  const fechaExpiracion = new Date(
    fechaGeneracion.getFullYear(),
    fechaGeneracion.getMonth() + 1,
    fechaGeneracion.getDate(),
  );

  if (ahora > fechaExpiracion) {
    throw new functions.https.HttpsError('failed-precondition', 'Este cupón ha expirado');
  }

  const updates = {};

  // ✅ Ahora escribe en user_rewards/{uidUsuario}/{rewardId}
  updates[`user_rewards/${uidUsuario}/${rewardId}/estado`] = 'cobrado';
  updates[`user_rewards/${uidUsuario}/${rewardId}/fechaCobro`] = ahora.toISOString();
  updates[`user_rewards/${uidUsuario}/${rewardId}/otorgadoPor`] = authUid;

  const notificacionId = ahora.getTime().toString();
  updates[`notificaciones/${uidUsuario}/${notificacionId}`] = {
    leida: false,
    mensaje: 'Gracias por disfrutar de nuestros productos. Sigue con nosotros para obtener más recompensas.',
    timestamp: ahora.toISOString(),
    tipo: 'recompensaCobrada',
    titulo: '¡Cupón canjeado con éxito! 🎉',
  };

  await db.ref().update(updates);

  return { success: true, cantidad, nombreProducto };
});

// ✅ Genera cupón de cumpleaños validando fecha en el servidor
exports.generarCuponCumpleanos = onCall(async (request) => {
  const authUid = request.auth?.uid;
  if (!authUid) {
    throw new functions.https.HttpsError('unauthenticated', 'Usuario no autenticado');
  }

  const clienteUid = request.data?.uid;
  if (!clienteUid) {
    throw new functions.https.HttpsError('invalid-argument', 'UID del cliente requerido');
  }

  const db = admin.database();

  const userSnap = await db.ref(`users/${clienteUid}`).once('value');
  const user = userSnap.val();

  if (!user) {
    throw new functions.https.HttpsError('not-found', 'Usuario no encontrado');
  }

  const ahora = new Date();
  const anioActual = ahora.getFullYear();
  const mesHoy = ahora.getMonth() + 1;
  const diaHoy = ahora.getDate();

  const cumpleStr = user['cumpleaños'] || '';
  const partes = cumpleStr.split('/');
  if (partes.length !== 3) {
    throw new functions.https.HttpsError('invalid-argument', 'Fecha de cumpleaños inválida');
  }
  const diaNac = parseInt(partes[0]);
  const mesNac = parseInt(partes[1]);

  if (diaHoy !== diaNac || mesHoy !== mesNac) {
    throw new functions.https.HttpsError('failed-precondition', 'Hoy no es el cumpleaños del usuario');
  }

  const yaExisteSnap = await db.ref(`birthday_rewards/${clienteUid}/${anioActual}`).once('value');
  if (yaExisteSnap.exists()) {
    throw new functions.https.HttpsError('already-exists', 'El cupón ya fue generado este año');
  }

  const timestamp = ahora.getTime();
  const rewardId = `reward_${timestamp}`;

  // ✅ Ahora guarda en user_rewards/{clienteUid}/{rewardId}
  await db.ref(`user_rewards/${clienteUid}/${rewardId}`).set({
    estado: 'pendiente',
    fechaCobro: '',
    fechaGeneracion: ahora.toISOString(),
    nombreProducto: 'Sorpresa de cumpleaños',
    uidUsuario: clienteUid,
  });

  await db.ref(`birthday_rewards/${clienteUid}/${anioActual}`).set({
    rewardId,
    fecha: ahora.toISOString(),
  });

  return { success: true, rewardId };
});

// ✅ Retorna cumpleañeros del día y lista completa — todo calculado en servidor
exports.obtenerCumpleanerosHoy = onCall(async (request) => {
  const authUid = request.auth?.uid;
  if (!authUid) {
    throw new functions.https.HttpsError('unauthenticated', 'Usuario no autenticado');
  }

  const db = admin.database();
  const ahora = new Date();
  const mesHoy = ahora.getMonth() + 1;
  const diaHoy = ahora.getDate();

  console.log(`✅ obtenerCumpleanerosHoy ejecutada por: ${authUid}`);
  console.log(`📅 Fecha del servidor: dia=${diaHoy}, mes=${mesHoy}, full=${ahora.toISOString()}`);

  const usersSnap = await db.ref('users').once('value');
  const usersData = usersSnap.val();

  if (!usersData) {
    console.log('⚠️ No hay usuarios en la base de datos');
    return { cumpleanerosHoy: [], todos: [], mesActual: mesHoy, diaActual: diaHoy };
  }

  const todos = [];

  for (const [userId, user] of Object.entries(usersData)) {
    if (user.rol !== 'Cliente') continue;

    const cumpleStr = user['cumpleaños'] || '';
    const partes = cumpleStr.split('/');
    if (partes.length !== 3) continue;

    const dia = parseInt(partes[0]);
    const mes = parseInt(partes[1]);
    if (isNaN(dia) || isNaN(mes)) continue;

    const esHoy = dia === diaHoy && mes === mesHoy;

    console.log(`👤 Cliente: ${user.nombre} | cumple: ${cumpleStr} | dia=${dia} mes=${mes} | esHoy=${esHoy}`);

    todos.push({
      uid: userId,
      nombre: user.nombre || 'Sin nombre',
      'cumpleaños': cumpleStr,
      dia,
      mes,
      telefono: user.telefono || '',
      esHoy,
    });
  }

  const cumpleanerosHoy = todos.filter(u => u.esHoy);
  const resto = todos.filter(u => !u.esHoy);

  console.log(`🎂 Cumpleañeros hoy (${diaHoy}/${mesHoy}): ${cumpleanerosHoy.length}`);
  console.log(`📋 Total clientes procesados: ${todos.length}`);

  resto.sort((a, b) => {
    const fechaA = new Date(ahora.getFullYear(), a.mes - 1, a.dia);
    const fechaB = new Date(ahora.getFullYear(), b.mes - 1, b.dia);
    if (fechaA < ahora) fechaA.setFullYear(ahora.getFullYear() + 1);
    if (fechaB < ahora) fechaB.setFullYear(ahora.getFullYear() + 1);
    return fechaA - fechaB;
  });

  return {
    cumpleanerosHoy,
    todos: [...cumpleanerosHoy, ...resto],
    mesActual: mesHoy,
    diaActual: diaHoy,
  };
});

// 🔹 Función HTTP temporal para pruebas manuales
exports.sendWeMissYouNotifications = functions.https.onRequest(async (req, res) => {
  try {
    const db = admin.database();
    const usersSnapshot = await db.ref("users").once("value");
    const users = usersSnapshot.val();

    if (!users) {
      return res.status(404).send("No hay usuarios para revisar.");
    }

    let count = 0;

    for (const uid in users) {
      const user = users[uid];
      const rol = (user.rol || "").toLowerCase();
      if (rol !== "cliente") continue;

      const lastLogin = user.last_login;
      const token = user.fcmToken;
      if (!lastLogin || !token) continue;

      const daysInactive = (Date.now() - lastLogin) / (1000 * 60 * 60 * 24);

      if (daysInactive >= 7) {
        const message = {
          token,
          notification: {
            title: "☕ ¡Te extrañamos en Don Chicho!",
            body: "Hace rato que no te vemos por aquí, ven por tu café favorito 😋",
          },
        };
        await admin.messaging().send(message);
        count++;
      }
    }

    res.status(200).send(`Enviadas ${count} notificaciones.`);

  } catch (error) {
    console.error("❌ Error al enviar notificaciones:", error);
    res.status(500).send("Error interno.");
  }
});

// 🔹 Función automática: todos los días a las 11:30 AM (hora de México)
exports.sendWeMissYouNotificationsAuto = onSchedule(
  {
    schedule: "30 11 * * *",
    timeZone: "America/Mexico_City",
  },
  async (event) => {
    try {
      const db = admin.database();
      const usersSnapshot = await db.ref("users").once("value");
      const users = usersSnapshot.val();

      if (!users) return null;

      let count = 0;

      for (const uid in users) {
        const user = users[uid];
        const rol = (user.rol || "").toLowerCase();
        if (rol !== "cliente") continue;

        const lastLogin = user.last_login;
        const token = user.fcmToken;
        if (!lastLogin || !token) continue;

        const daysInactive = (Date.now() - lastLogin) / (1000 * 60 * 60 * 24);

        if (daysInactive >= 7) {
          const message = {
            token,
            notification: {
              title: "☕ ¡Te extrañamos en Don Chicho!",
              body: "Hace rato que no te vemos por aquí, ven por tu café favorito 😋",
            },
          };
          await admin.messaging().send(message);
          count++;
        }
      }

      console.log(`✅ Se enviaron ${count} notificaciones automáticas.`);
      return null;

    } catch (error) {
      console.error("❌ Error al enviar notificaciones automáticas:", error);
      return null;
    }
  }
);

// ✅ Reclamar recompensa con transacción atómica
exports.reclamarRecompensa = onCall(async (request) => {
  const uid = request.auth?.uid;

  if (!uid) {
    throw new functions.https.HttpsError('unauthenticated', 'Usuario no autenticado');
  }

  const db = admin.database();

  const productoSeleccionadoSnap = await db.ref(`users/${uid}/productoSeleccionado`).once('value');
  const idProducto = productoSeleccionadoSnap.val();

  if (!idProducto) {
    throw new functions.https.HttpsError('not-found', 'No tienes un producto seleccionado');
  }

  const productoSnap = await db.ref(`productos/${idProducto}`).once('value');
  if (!productoSnap.exists()) {
    throw new functions.https.HttpsError('not-found', 'Producto no encontrado');
  }

  const producto = productoSnap.val();
  const precioProducto = parseInt(producto.precio) || 0;
  const nombreProducto = producto.nombre || 'Producto sin nombre';
  const cantidad = request.data.cantidad || 1;
  const totalPuntos = precioProducto * cantidad;

  const userQrsRef = db.ref(`user_qrs/${uid}`);
  const qrsSnap = await userQrsRef.get();

  if (!qrsSnap.exists()) {
    throw new functions.https.HttpsError('failed-precondition', 'No tienes puntos disponibles');
  }

  const ahora = Date.now();
  const qrsData = qrsSnap.val();

  let puntosValidos = 0;
  const qrsValidos = [];

  for (const [qrId, qr] of Object.entries(qrsData)) {
    const vencido = qr.vencido || false;
    const expiration = parseInt(qr.expirationDate) || 0;
    const points = parseInt(qr.points) || 0;
    const timestampObtenido = parseInt(qr.timestampObtenido) || 0;

    if (!vencido && ahora <= expiration && points > 0) {
      puntosValidos += points;
      qrsValidos.push({ id: qrId, points, timestampObtenido, expiration });
    }
  }

  if (puntosValidos < totalPuntos) {
    throw new functions.https.HttpsError('failed-precondition', 'No tienes suficientes puntos válidos');
  }

  qrsValidos.sort((a, b) => a.timestampObtenido - b.timestampObtenido);

  const updates = {};
  let puntosRestantes = totalPuntos;

  for (const qr of qrsValidos) {
    if (puntosRestantes <= 0) break;

    if (qr.points <= puntosRestantes) {
      puntosRestantes -= qr.points;
      updates[`user_qrs/${uid}/${qr.id}/vencido`] = true;
      updates[`user_qrs/${uid}/${qr.id}/points`] = 0;
    } else {
      updates[`user_qrs/${uid}/${qr.id}/points`] = qr.points - puntosRestantes;
      puntosRestantes = 0;
    }
  }

  const nuevoTotal = puntosValidos - totalPuntos;
  updates[`users/${uid}/puntos`] = nuevoTotal;

  // ✅ Ahora guarda en user_rewards/{uid}/{rewardId}
  const rewardRef = db.ref(`user_rewards/${uid}`).push();
  const rewardId = rewardRef.key;
  updates[`user_rewards/${uid}/${rewardId}`] = {
    uidUsuario: uid,
    fechaGeneracion: new Date().toISOString(),
    estado: 'pendiente',
    fechaCobro: '',
    nombreProducto,
    cantidad,
    precioUnitario: precioProducto,
    totalPuntos,
  };

  const notifRef = db.ref(`notificaciones/${uid}`).push();
  updates[`notificaciones/${uid}/${notifRef.key}`] = {
    titulo: 'Recompensa reclamada 🎁',
    mensaje: 'Has reclamado una recompensa. Muestra tu cupón en una sucursal para canjearlo.',
    tipo: 'recompensa',
    timestamp: new Date().toISOString(),
    leida: false,
  };

  await db.ref().update(updates);

  return { success: true, rewardId, nuevoTotal };
});