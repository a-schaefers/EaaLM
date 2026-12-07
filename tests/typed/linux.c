#define SWAP(a, b)			\
	do {				\
		int tmp = (a);		\
		(a) = (b);		\
		(b) = tmp;		\
	} while (0)

/*
 * A comment is not a comment to tree-sitter until it is closed.
 */
static const int table[2][2] = {
	{ 1, 2 },
	{ 3, 4 },
};

int classify(int n)
{
	switch (n) {
	case 0:
		return 1;
	default:
		for (int i = 0; i < n; i++) {
			if (i % 2)
				n--;
		}
	}
#ifdef DEBUG
	print(n);
#endif
	return n;
}
