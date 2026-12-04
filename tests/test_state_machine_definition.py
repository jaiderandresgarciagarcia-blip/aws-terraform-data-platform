"""Revisa la definición ASL sin desplegarla: JSON válido, estados alcanzables y manejo de errores."""

import json
import re
from pathlib import Path

import pytest

ASL = Path(__file__).resolve().parents[1] / "modules" / "csv_pipeline" / "templates" / "csv_pipeline.asl.json"
FAKE_ARN = "arn:aws:lambda:us-east-1:123456789012:function:fake"


@pytest.fixture(scope="module")
def definition() -> dict:
    # Reemplaza las variables de templatefile() como lo haría Terraform.
    rendered = re.sub(r"\$\{[a-z_]+\}", FAKE_ARN, ASL.read_text(encoding="utf-8"))
    return json.loads(rendered)


def _next_states(state: dict) -> set[str]:
    targets = {state.get("Next"), state.get("Default")}
    targets |= {c["Next"] for c in state.get("Choices", [])}
    targets |= {c["Next"] for c in state.get("Catch", [])}
    return {t for t in targets if t}


def test_sin_variables_sin_reemplazar():
    names = set(re.findall(r"\$\{([a-z_]+)\}", ASL.read_text(encoding="utf-8")))
    assert names == {"validate_lambda_arn", "move_lambda_arn"}


def test_todos_los_estados_son_alcanzables(definition):
    states = definition["States"]
    seen, pending = set(), [definition["StartAt"]]
    while pending:
        name = pending.pop()
        if name in seen:
            continue
        assert name in states, f"Transición a un estado que no existe: {name}"
        seen.add(name)
        pending.extend(_next_states(states[name]))
    assert seen == set(states), f"Estados inalcanzables: {set(states) - seen}"


def test_cada_task_tiene_retry_y_catch(definition):
    for name, state in definition["States"].items():
        if state["Type"] == "Task":
            assert state.get("Retry"), f"{name} no tiene Retry"
            assert any("States.ALL" in c["ErrorEquals"] for c in state.get("Catch", [])), f"{name} no captura errores"


def test_todo_camino_termina(definition):
    for name, state in definition["States"].items():
        terminal = state["Type"] in {"Succeed", "Fail"} or state.get("End") is True
        assert terminal or _next_states(state), f"{name} no tiene salida"
