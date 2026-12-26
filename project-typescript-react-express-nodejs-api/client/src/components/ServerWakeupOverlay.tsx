import React, { useEffect, useState } from 'react';
import { subscribeApiActivity } from '../api/client';

const SHOW_DELAY_MS = 1500;

export function ServerWakeupOverlay() {
  const [visible, setVisible] = useState(false);
  const [elapsedSeconds, setElapsedSeconds] = useState(0);

  useEffect(() => {
    let showTimer: number | undefined;
    let tickTimer: number | undefined;

    const clearTimers = () => {
      if (showTimer !== undefined) {
        window.clearTimeout(showTimer);
        showTimer = undefined;
      }
      if (tickTimer !== undefined) {
        window.clearInterval(tickTimer);
        tickTimer = undefined;
      }
    };

    const unsubscribe = subscribeApiActivity(({ activeCount, startedAt }) => {
      if (activeCount > 0 && startedAt !== null) {
        if (showTimer === undefined && tickTimer === undefined) {
          const updateElapsed = () => {
            setElapsedSeconds(Math.max(1, Math.floor((Date.now() - startedAt) / 1000)));
          };
          const remaining = Math.max(0, SHOW_DELAY_MS - (Date.now() - startedAt));
          showTimer = window.setTimeout(() => {
            showTimer = undefined;
            updateElapsed();
            setVisible(true);
            tickTimer = window.setInterval(updateElapsed, 1000);
          }, remaining);
        }
      } else {
        clearTimers();
        setVisible(false);
        setElapsedSeconds(0);
      }
    });

    return () => {
      unsubscribe();
      clearTimers();
    };
  }, []);

  if (!visible) return null;

  return (
    <div className="wakeup-backdrop" role="dialog" aria-modal="true" aria-labelledby="wakeup-title">
      <div className="wakeup-card">
        <div className="wakeup-spinner" aria-hidden="true" />
        <h2 id="wakeup-title" className="wakeup-title">กำลังปลุกเซิร์ฟเวอร์ Backend...</h2>
        <p className="wakeup-timer" aria-live="polite">
          กำลังเชื่อมต่อ ({elapsedSeconds} วินาที)...
        </p>

        <div className="wakeup-info">
          <p className="wakeup-info-heading">
            <svg
              width="16"
              height="16"
              viewBox="0 0 24 24"
              fill="none"
              aria-hidden="true"
              className="wakeup-info-icon"
            >
              <circle cx="12" cy="12" r="10" fill="#2563eb" />
              <path d="M12 10.5v5.5" stroke="#ffffff" strokeWidth="2.2" strokeLinecap="round" />
              <circle cx="12" cy="7.2" r="1.25" fill="#ffffff" />
            </svg>
            <span>แจ้งเตือน Render Free Tier (Cold Start)</span>
          </p>
          <p className="wakeup-info-th">
            เนื่องจาก Backend ใช้ <strong>Render Free Tier</strong> การโหลดครั้งแรกหลังจากที่ไม่ได้ใช้งานนาน
            อาจใช้เวลาปลุกระบบประมาณ <strong>10–15 วินาที</strong> (เปิดใช้งานทันทีในช่วง 08:00 – 20:00 น.)
          </p>
          <p className="wakeup-info-en">
            The backend runs on the <strong>Render Free Tier</strong>. Outside 08:00 – 20:00 ICT,
            the first request after inactivity may take <strong>10–15 seconds</strong> to wake up.
          </p>
        </div>
      </div>
    </div>
  );
}
