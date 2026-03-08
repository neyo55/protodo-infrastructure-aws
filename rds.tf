# rds.tf

# resources for RDS (Relational Database Service) and its components
resource "aws_db_instance" "default" {
  # === REFACTORED VARIABLES ===
  allocated_storage = var.db_allocated_storage
  engine_version    = var.db_engine_version
  instance_class    = var.db_instance_class
  password          = var.db_password
  # ============================

  engine   = "postgres"
  db_name  = "todo_db"
  username = "todo_user"

  # Note: Parameter group family must match the version (postgres13)
  parameter_group_name = "default.postgres${var.db_engine_version}"

  skip_final_snapshot    = true
  publicly_accessible    = true
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.default.name
}

resource "aws_db_subnet_group" "default" {
  name       = "main"
  subnet_ids = [aws_subnet.public_1.id, aws_subnet.public_2.id]
}







# resource "aws_db_instance" "default" {
#   allocated_storage      = 20
#   engine                 = "postgres"
#   engine_version         = "13"
#   instance_class         = "db.t3.micro"
#   db_name                = "todo_db"
#   username               = "todo_user"
#   password               = var.db_password
#   parameter_group_name   = "default.postgres13"
#   skip_final_snapshot    = true
#   publicly_accessible    = true
#   vpc_security_group_ids = [aws_security_group.db_sg.id]
#   db_subnet_group_name   = aws_db_subnet_group.default.name
# }

# resource "aws_db_subnet_group" "default" {
#   name       = "main"
#   subnet_ids = [aws_subnet.public_1.id, aws_subnet.public_2.id]
# }