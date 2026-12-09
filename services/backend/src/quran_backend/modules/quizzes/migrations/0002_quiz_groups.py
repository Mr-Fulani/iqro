"""The course working groups get the same rights on quizzes (docs/courses/plan.md, 6.4).

Editors write questions; the religious reviewer signs a release; the publisher
publishes, hides and rolls back.
"""

from typing import Any

from django.contrib.auth.management import create_permissions
from django.db import migrations

READ = (
    "view_quiz",
    "view_quizquestion",
    "view_quizoption",
    "view_quizrelease",
    "view_quizdocument",
)
GROUPS = {
    "Редактор курсов": (
        *READ,
        *(
            f"{action}_{model}"
            for model in ("quiz", "quizquestion", "quizoption")
            for action in ("add", "change", "delete")
        ),
    ),
    "Религиозный рецензент": (*READ, "sign_quiz"),
    "Публикатор": (*READ, "publish_quiz"),
}


def grant(apps: Any, _schema_editor: Any) -> None:
    app_config = apps.get_app_config("quizzes")
    app_config.models_module = True
    create_permissions(app_config, apps=apps, verbosity=0)
    app_config.models_module = None

    Group = apps.get_model("auth", "Group")
    Permission = apps.get_model("auth", "Permission")
    for name, codenames in GROUPS.items():
        group, _ = Group.objects.get_or_create(name=name)
        group.permissions.add(
            *Permission.objects.filter(content_type__app_label="quizzes", codename__in=codenames)
        )


def revoke(apps: Any, _schema_editor: Any) -> None:
    Group = apps.get_model("auth", "Group")
    Permission = apps.get_model("auth", "Permission")
    for name in GROUPS:
        group = Group.objects.filter(name=name).first()
        if group is not None:
            group.permissions.remove(*Permission.objects.filter(content_type__app_label="quizzes"))


class Migration(migrations.Migration):
    dependencies = [
        ("quizzes", "0001_initial"),
        ("courses", "0002_course_groups"),
        ("auth", "0012_alter_user_first_name_max_length"),
        ("contenttypes", "0002_remove_content_type_name"),
    ]

    operations = [migrations.RunPython(grant, revoke)]
