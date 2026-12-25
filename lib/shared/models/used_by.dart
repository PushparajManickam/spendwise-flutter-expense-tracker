enum UserKind { budget, recurring, goal }

/// Something that still needs an account or a category. A recurring transfer
/// without a note has no name.
typedef UsedBy = ({UserKind kind, String? name});
