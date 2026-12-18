from __future__ import annotations

import asyncio
import time
from dataclasses import dataclass, field


@dataclass
class NotificationDispatchRecord:
    request_id: int
    donor_ids: list[int]
    blood_type: str
    urgency: str
    hospital_name: str
    dispatched_at_epoch: float
    dispatch_latency_ms: float
    channel: str = "fcm_async_queue"


class AsyncNotificationDispatcher:
    """Acil kan çağrılarını düşük gecikmeyle asenkron kuyruk üzerinden iletir."""

    def __init__(self) -> None:
        self._records: list[NotificationDispatchRecord] = []

    @property
    def records(self) -> list[NotificationDispatchRecord]:
        return list(self._records)

    def clear(self) -> None:
        self._records.clear()

    async def dispatch_emergency_alert(
        self,
        *,
        request_id: int,
        donor_ids: list[int],
        blood_type: str,
        urgency: str,
        hospital_name: str,
    ) -> NotificationDispatchRecord:
        started = time.perf_counter()
        # Non-blocking async yield simulating FCM push queue enqueue
        await asyncio.sleep(0)
        latency_ms = round((time.perf_counter() - started) * 1000.0, 3)

        record = NotificationDispatchRecord(
            request_id=request_id,
            donor_ids=list(donor_ids),
            blood_type=blood_type,
            urgency=urgency,
            hospital_name=hospital_name,
            dispatched_at_epoch=time.time(),
            dispatch_latency_ms=latency_ms,
        )
        self._records.append(record)
        return record


notification_dispatcher = AsyncNotificationDispatcher()
