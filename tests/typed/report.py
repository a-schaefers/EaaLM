def report(
    rows,
    title="Report",
):
    result = {
        "title": title,
        "rows": [
            row
            for row in rows
        ],
    }
    if not rows:
        return None
    for row in rows:
        print(row)
    return result
