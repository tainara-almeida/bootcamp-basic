import os
import psycopg2
from flask import Flask, render_template, request, redirect, url_for

app = Flask(__name__)

def get_db_connection():
    """Cria uma conexão com o banco de dados AlloyDB."""
    try:
        conn = psycopg2.connect(
            host=os.environ.get('DB_HOST'),
            dbname=os.environ.get('DB_NAME'),
            user=os.environ.get('DB_USER'),
            password=os.environ.get('DB_PASS')
        )
        return conn
    except psycopg2.OperationalError as e:
        print(f"Erro ao conectar ao banco de dados: {e}")
        # Em um app real, você trataria isso de forma mais robusta (ex: retry, logging)
        return None

def init_db():
    """Cria a tabela de mensagens se ela não existir."""
    conn = get_db_connection()
    if conn is None:
        print("Não foi possível inicializar o banco de dados. Conexão falhou.")
        return
        
    with conn.cursor() as cur:
        cur.execute("""
            CREATE TABLE IF NOT EXISTS mensagens (
                id SERIAL PRIMARY KEY,
                nome VARCHAR(100) NOT NULL,
                telefone VARCHAR(20) NOT NULL,
                mensagem TEXT NOT NULL,
                data_criacao TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
            );
        """)
    conn.commit()
    conn.close()
    print("Tabela 'mensagens' verificada/criada com sucesso.")

@app.route('/')
def index():
    """Renderiza a página inicial com o formulário."""
    return render_template('index.html')

@app.route('/submit', methods=['POST'])
def submit():
    """Recebe os dados do formulário e salva no banco de dados."""
    nome = request.form['nome']
    telefone = request.form['telefone']
    mensagem = request.form['mensagem']

    conn = get_db_connection()
    if conn is None:
        return "Erro: Não foi possível conectar ao banco de dados.", 500

    with conn.cursor() as cur:
        # Usar parâmetros previne SQL Injection
        cur.execute(
            "INSERT INTO mensagens (nome, telefone, mensagem) VALUES (%s, %s, %s)",
            (nome, telefone, mensagem)
        )
    conn.commit()
    conn.close()
    
    # Re-renderiza a página com uma mensagem de sucesso
    return render_template('index.html', message="Mensagem enviada com sucesso!")

if __name__ == '__main__':
    # Inicializa o banco de dados na primeira execução
    init_db()
    # O Gunicorn usará o objeto 'app', esta parte é para desenvolvimento local
    app.run(host='0.0.0.0', port=8080, debug=True)
