from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import or_
from typing import List
from .. import database, models, schemas, auth_jwt

router = APIRouter(prefix="/notifications", tags=["Notifications"])


# 1. Kullanıcının bildirimlerini listeleme (kendisine özel + genel duyurular)
@router.get("/", response_model=List[schemas.NotificationResponse])
def get_user_notifications(
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    notifications = (
        db.query(models.Notification)
        .filter(
            or_(
                models.Notification.user_id == current_user.id,
                models.Notification.user_id == None,
            )
        )
        .order_by(models.Notification.created_at.desc())
        .all()
    )
    return notifications


# 2. Bildirimi okundu olarak işaretleme
@router.put("/{notification_id}/read")
def mark_notification_read(
    notification_id: int,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_user),
):
    notif = (
        db.query(models.Notification)
        .filter(models.Notification.id == notification_id)
        .first()
    )
    if notif and (notif.user_id == current_user.id or notif.user_id is None):
        notif.is_read = True
        db.commit()
    return {"status": "success"}


# 3. Admin Toplu / Hedefli Bildirim Gönderme
@router.post("/admin/send")
def admin_send_notification(
    payload: schemas.NotificationCreate,
    db: Session = Depends(database.get_db),
    current_user: models.User = Depends(auth_jwt.get_current_admin_user),
):
    target_users = []

    if payload.target_type == "all":
        # Genel bildirim olarak tek kayıt veya tüm kullanıcılara ekleme
        new_notif = models.Notification(
            user_id=None,
            title=payload.title,
            message=payload.message,
            type="duyuru",
        )
        db.add(new_notif)
        db.commit()
        return {"detail": "Bildirim tüm kullanıcılara başarıyla yayınlandı!"}

    elif payload.target_type == "specific_users" and payload.user_ids:
        target_users = (
            db.query(models.User)
            .filter(models.User.id.in_(payload.user_ids))
            .all()
        )

    elif payload.target_type == "no_orders":
        # Hiç sipariş vermemiş kullanıcılar
        target_users = (
            db.query(models.User)
            .filter(~models.User.orders.any())
            .all()
        )

    elif payload.target_type == "with_orders":
        # En az 1 sipariş vermiş müşteriler
        target_users = (
            db.query(models.User)
            .filter(models.User.orders.any())
            .all()
        )

    count = 0
    for u in target_users:
        db.add(
            models.Notification(
                user_id=u.id,
                title=payload.title,
                message=payload.message,
                type="kampanya",
            )
        )
        count += 1

    db.commit()
    return {"detail": f"Bildirim {count} kullanıcıya başarıyla iletildi!"}
