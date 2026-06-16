const db = require('../../config/db');

class AppError extends Error {
  constructor(msg, code = 400) { super(msg); this.statusCode = code; }
}

async function getStudentRecord(userId) {
  const [[s]] = await db.query(
    `SELECT s.id, s.first_name, s.last_name, s.class_id,
            c.name AS class_name, c.level
     FROM students s JOIN classes c ON c.id = s.class_id
     WHERE s.student_user_id = ? AND s.is_active = 1`,
    [userId],
  );
  if (!s) throw new AppError('Dossier élève introuvable.', 404);
  return s;
}

async function getGrades(userId) {
  const s = await getStudentRecord(userId);
  const [rows] = await db.query(`
    SELECT g.subject, g.label, g.value, g.coefficient, g.trimester, g.graded_at,
           u.full_name AS teacher_name
    FROM grades g JOIN users u ON u.id = g.teacher_id
    WHERE g.student_id = ? ORDER BY g.graded_at DESC
  `, [s.id]);
  return rows;
}

async function getHomework(userId) {
  const s = await getStudentRecord(userId);
  const [rows] = await db.query(`
    SELECT h.subject, h.description, h.due_date, u.full_name AS teacher_name
    FROM homework h JOIN users u ON u.id = h.teacher_id
    WHERE h.class_id = ? ORDER BY h.due_date
  `, [s.class_id]);
  return rows;
}

async function getSchedule(userId) {
  const s = await getStudentRecord(userId);
  const [rows] = await db.query(`
    SELECT sc.day_of_week, sc.start_time, sc.end_time, sc.subject, sc.room,
           u.full_name AS teacher_name
    FROM schedules sc JOIN users u ON u.id = sc.teacher_id
    WHERE sc.class_id = ?
    ORDER BY FIELD(sc.day_of_week,'lundi','mardi','mercredi','jeudi','vendredi','samedi'), sc.start_time
  `, [s.class_id]);
  return rows;
}

async function getAbsences(userId) {
  const s = await getStudentRecord(userId);
  const [rows] = await db.query(`
    SELECT a.date, a.status, a.reason, c.name AS class_name
    FROM attendance a JOIN classes c ON c.id = a.class_id
    WHERE a.student_id = ? ORDER BY a.date DESC
  `, [s.id]);
  return rows;
}

async function getNotices() {
  const [rows] = await db.query(`
    SELECT title, content, type, created_at
    FROM notices
    WHERE is_active=1 AND target_role IN ('all','student')
    ORDER BY created_at DESC
  `);
  return rows;
}

module.exports = { getGrades, getHomework, getSchedule, getAbsences, getNotices };
