if 'data_loader' not in globals():
    from mage_ai.data_preparation.decorators import data_loader
if 'test' not in globals():
    from mage_ai.data_preparation.decorators import test


@data_loader
def generate_tasks(*args, **kwargs):
    """
    Generador dinámico que produce combinaciones de year y month.
    Mage usará cada par como kwargs para ejecutar el siguiente bloque.
    """
    years = [2015, 2016, 2017]
    months = [f'{m:02d}' for m in range(1, 13)]

    # Generamos y ordenamos explícitamente para asegurar orden cronológico
    tasks = sorted(
        [{'year': y, 'month': m} for y in years for m in months],
        key=lambda t: (t['year'], t['month'])
    )

    print(f"✅ Generadas {len(tasks)} tareas para procesamiento dinámico")
    print(f"📌 Primeras 3 tareas: {tasks[:3]}")  # debug
    return tasks


@test
def test_output(output, *args) -> None:
    """
    Test para cada tarea individual.
    En generadores dinámicos, este test se ejecuta para cada dict por separado.
    """
    assert isinstance(output, dict)
    assert 'year' in output
    assert 'month' in output
    assert isinstance(output['year'], int)
    assert isinstance(output['month'], str)
    assert len(output['month']) == 2
    assert 1 <= int(output['month']) <= 12
