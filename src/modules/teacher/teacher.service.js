const db           = require('../../config/db');
const { pushToUsers } = require('../../utils/notify');

class AppError extends Error {
  constructor(msg, code = 400) { super(msg); this.statusCode = code; }
}

async function getMyClasses(teacherId) {
  const [rows] = await db.query(`
    SELECT c.id, c.name, c.level, c.section, ct.subject,
           COUNT(s.id) AS student_count
    FROM class_teachers ct
    JOIN classes  c ON c.id = ct.class_id AND c.is_active = 1
    LEFT JOIN students s ON s.class_id = c.id AND s.is_active = 1
    WHERE ct.teacher_id = ?
    GROUP BY c.id, ct.subject
    ORDER BY c.name
  `, [teacherId]);
  return rows;
}

async function getClassStudents(classId, teacherId) {
  // verify teacher belongs to this class
  const [[ct]] = await db.query(
    'SELECT id FROM class_teachers WHERE class_id=? AND teacher_id=?',
    [classId, teacherId],
  );
  if (!ct) throw new AppError('Accès non autorisé à cette classe.', 403);

  const [rows] = await db.query(`
    SELECT s.id, s.first_name, s.last_name, s.gender, s.birth_date
    FROM students s WHERE s.class_id=? AND s.is_active=1
    ORDER BY s.last_name, s.first_name
  `, [classId]);
  return rows;
}

async function markAttendance({ classId, date, records }, teacherId) {
  const [[ct]] = await db.query(
    'SELECT id FROM class_teachers WHERE class_id=? AND teacher_id=?',
    [classId, teacherId],
  );
  if (!ct) throw new AppError('Accès non autorisé.', 403);

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    for (const { studentId, status, reason } of records) {
      await conn.query(`
        INSERT INTO attendance (student_id, class_id, date, status, reason, marked_by)
        VALUES (?,?,?,?,?,?)
        ON DUPLICATE KEY UPDATE status=VALUES(status), reason=VALUES(reason)
      `, [studentId, classId, date, status, reason || null, teacherId]);
    }
    await conn.commit();

    // Push notification to parents of absent students
    const absentIds = records.filter(r => r.status === 'absent').map(r => r.studentId);
    if (absentIds.length) {
      const [parents] = await db.query(
        `SELECT DISTINCT s.parent_id FROM students s WHERE s.id IN (${absentIds.map(() => '?').join(',')}) AND s.parent_id IS NOT NULL`,
        absentIds,
      );
      const parentIds = parents.map(p => p.parent_id);
      if (parentIds.length) {
        pushToUsers(parentIds, {
          title: 'Absence signalée',
          body:  `Votre enfant a été marqué absent le ${date}.`,
          data:  { type: 'absence', date },
        });
      }
    }
  } catch (e) { await conn.rollback(); throw e; }
  finally { conn.release(); }
}

async function addGrade(data, teacherId) {
  const [[ct]] = await db.query(
    'SELECT id FROM class_teachers WHERE class_id=? AND teacher_id=?',
    [data.classId, teacherId],
  );
  if (!ct) throw new AppError('Accès non autorisé.', 403);

  const [[sy]] = await db.query('SELECT id FROM school_years WHERE is_active=1 LIMIT 1');
  if (!sy) throw new AppError('Aucune année scolaire active.', 400);

  const [r] = await db.query(
    `INSERT INTO grades (student_id, class_id, school_year_id, teacher_id, subject, label, value, coefficient, trimester, graded_at)
     VALUES (?,?,?,?,?,?,?,?,?,?)`,
    [data.studentId, data.classId, sy.id, teacherId, data.subject,
     data.label, data.value, data.coefficient || 1, data.trimester || 1,
     data.gradedAt || new Date().toISOString().slice(0,10)],
  );

  // Notify parent
  const [[student]] = await db.query('SELECT parent_id FROM students WHERE id=?', [data.studentId]);
  if (student?.parent_id) {
    pushToUsers([student.parent_id], {
      title: 'Nouvelle note',
      body:  `${data.subject} : ${data.value}/20 — ${data.label}`,
      data:  { type: 'grade' },
    });
  }

  return r.insertId;
}

async function getGradesByClass(classId, teacherId) {
  const [rows] = await db.query(`
    SELECT g.*, CONCAT(s.first_name,' ',s.last_name) AS student_name
    FROM grades g JOIN students s ON s.id = g.student_id
    WHERE g.class_id=? AND g.teacher_id=?
    ORDER BY g.graded_at DESC
  `, [classId, teacherId]);
  return rows;
}

async function deleteGrade(id, teacherId) {
  const [r] = await db.query(
    'DELETE FROM grades WHERE id=? AND teacher_id=?',
    [id, teacherId],
  );
  if (!r.affectedRows) throw new AppError('Note introuvable ou accès refusé.', 404);
}

async function publishHomework(data, teacherId) {
  const [[ct]] = await db.query(
    'SELECT id FROM class_teachers WHERE class_id=? AND teacher_id=?',
    [data.classId, teacherId],
  );
  if (!ct) throw new AppError('Accès non autorisé.', 403);

  const [r] = await db.query(
    'INSERT INTO homework (class_id, teacher_id, subject, description, due_date) VALUES (?,?,?,?,?)',
    [data.classId, teacherId, data.subject, data.description, data.dueDate],
  );

  // Notify parents of the class
  const [parents] = await db.query(
    `SELECT DISTINCT s.parent_id FROM students s WHERE s.class_id=? AND s.parent_id IS NOT NULL AND s.is_active=1`,
    [data.classId],
  );
  pushToUsers(parents.map(p => p.parent_id), {
    title: 'Nouveau devoir',
    body:  `${data.subject} — à rendre le ${data.dueDate}`,
    data:  { type: 'homework' },
  });

  return r.insertId;
}

async function getHomework(classId, teacherId) {
  const [rows] = await db.query(
    `SELECT * FROM homework WHERE class_id=? AND teacher_id=? ORDER BY due_date DESC`,
    [classId, teacherId],
  );
  return rows;
}

async function deleteHomework(id, teacherId) {
  const [r] = await db.query('DELETE FROM homework WHERE id=? AND teacher_id=?', [id, teacherId]);
  if (!r.affectedRows) throw new AppError('Devoir introuvable.', 404);
}

async function getAttendanceForClass(classId, date, teacherId) {
  const [[ct]] = await db.query(
    'SELECT id FROM class_teachers WHERE class_id=? AND teacher_id=?',
    [classId, teacherId],
  );
  if (!ct) throw new AppError('Accès non autorisé.', 403);

  const [rows] = await db.query(`
    SELECT s.id AS student_id, CONCAT(s.first_name,' ',s.last_name) AS student_name,
           COALESCE(a.status,'present') AS status, a.reason
    FROM students s
    LEFT JOIN attendance a ON a.student_id=s.id AND a.class_id=? AND a.date=?
    WHERE s.class_id=? AND s.is_active=1
    ORDER BY s.last_name, s.first_name
  `, [classId, date, classId]);
  return rows;
}

module.exports = {
  getMyClasses, getClassStudents, markAttendance,
  addGrade, getGradesByClass, deleteGrade,
  publishHomework, getHomework, deleteHomework,
  getAttendanceForClass,
};
