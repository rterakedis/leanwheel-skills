"""Print a catalog to the terminal."""

PER_PAGE = 10


def show(items, page):
    if not items:
        print("Your catalog is empty.")
        return
    pages = -(-len(items) // PER_PAGE)
    if page > pages:
        print("No more items.")
        return
    print(f"Showing page {page} of {pages}.")
    start = (page - 1) * PER_PAGE
    for item in items[start:start + PER_PAGE]:
        print(item)
