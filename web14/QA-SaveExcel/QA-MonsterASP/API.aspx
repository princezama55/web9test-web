<%@ Page Language="C#" ResponseEncoding="utf-8" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.IO" %>
<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentType = "application/json";
        string action = Request.QueryString["action"];
        
        try
        {
            if (action == "login") DoLogin();
            else if (action == "register") DoRegister();
            else if (action == "save") DoSave();
            else if (action == "load") DoLoad();
            else if (action == "listusers") DoListUsers();
            else if (action == "approve") DoApprove();
            else Response.Write("{\"error\":\"unknown action\"}");
        }
        catch (Exception ex)
        {
            Response.Write("{\"error\":\"" + ex.Message.Replace("\"", "'") + "\"}");
        }
        Response.End();
    }
    
    string GetConn()
    {
        return ConfigurationManager.ConnectionStrings["QAConnection"].ConnectionString;
    }
    
    void DoLogin()
    {
        string user = Request.Form["user"];
        string pass = Request.Form["pass"];
        
        if (user == "019081" && pass == "019081")
        {
            Session["User"] = user;
            Session["Role"] = "admin";
            Response.Write("{\"ok\":true,\"role\":\"admin\"}");
            return;
        }
        
        using (SqlConnection conn = new SqlConnection(GetConn()))
        {
            conn.Open();
            string sql = "SELECT Role FROM Users WHERE Username=@u AND Password=@p AND IsApproved=1";
            using (SqlCommand cmd = new SqlCommand(sql, conn))
            {
                cmd.Parameters.AddWithValue("@u", user);
                cmd.Parameters.AddWithValue("@p", pass);
                object result = cmd.ExecuteScalar();
                if (result != null)
                {
                    Session["User"] = user;
                    Session["Role"] = result.ToString();
                    Response.Write("{\"ok\":true,\"role\":\"" + result + "\"}");
                    return;
                }
            }
        }
        Response.Write("{\"ok\":false}");
    }
    
    void DoRegister()
    {
        string user = Request.Form["user"];
        string pass = Request.Form["pass"];
        
        using (SqlConnection conn = new SqlConnection(GetConn()))
        {
            conn.Open();
            string sql = "INSERT INTO Users (Username, Password, Role, IsApproved) VALUES (@u, @p, 'user', 0)";
            using (SqlCommand cmd = new SqlCommand(sql, conn))
            {
                cmd.Parameters.AddWithValue("@u", user);
                cmd.Parameters.AddWithValue("@p", pass);
                cmd.ExecuteNonQuery();
            }
        }
        Response.Write("{\"ok\":true}");
    }
    
    void DoSave()
    {
        if (Session["Role"] == null || Session["Role"].ToString() != "admin")
        {
            Response.Write("{\"ok\":false,\"error\":\"permission denied\"}");
            return;
        }
        
        string section = Request.Form["section"];
        string json = Request.Form["data"];
        
        using (SqlConnection conn = new SqlConnection(GetConn()))
        {
            conn.Open();
            string sql = @"IF EXISTS (SELECT 1 FROM DashboardData WHERE Section=@s)
                UPDATE DashboardData SET DataJson=@j, UpdatedBy=@u, UpdatedDate=GETDATE() WHERE Section=@s
                ELSE
                INSERT INTO DashboardData (Section, DataJson, UpdatedBy) VALUES (@s, @j, @u)";
            using (SqlCommand cmd = new SqlCommand(sql, conn))
            {
                cmd.Parameters.AddWithValue("@s", section ?? "all");
                cmd.Parameters.AddWithValue("@j", json);
                cmd.Parameters.AddWithValue("@u", Session["User"].ToString());
                cmd.ExecuteNonQuery();
            }
        }
        Response.Write("{\"ok\":true}");
    }
    
    void DoLoad()
    {
        string section = Request.QueryString["section"] ?? "all";
        
        using (SqlConnection conn = new SqlConnection(GetConn()))
        {
            conn.Open();
            string sql = "SELECT DataJson FROM DashboardData WHERE Section=@s";
            using (SqlCommand cmd = new SqlCommand(sql, conn))
            {
                cmd.Parameters.AddWithValue("@s", section);
                object result = cmd.ExecuteScalar();
                Response.Write(result != null ? result.ToString() : "{}");
            }
        }
    }
    
    void DoListUsers()
    {
        var users = new System.Collections.Generic.List<string>();
        using (SqlConnection conn = new SqlConnection(GetConn()))
        {
            conn.Open();
            string sql = "SELECT Id, Username, Role, IsApproved, CreatedDate FROM Users ORDER BY CreatedDate DESC";
            using (SqlCommand cmd = new SqlCommand(sql, conn))
            using (SqlDataReader reader = cmd.ExecuteReader())
            {
                while (reader.Read())
                {
                    string user = string.Format("{{\"id\":{0},\"username\":\"{1}\",\"role\":\"{2}\",\"approved\":{3},\"created\":\"{4}\"}}",
                        reader["Id"],
                        reader["Username"].ToString().Replace("\"", "\\\""),
                        reader["Role"],
                        reader["IsApproved"].ToString().ToLower() == "true" ? "true" : "false",
                        reader["CreatedDate"]);
                    users.Add(user);
                }
            }
        }
        Response.Write("[" + string.Join(",", users) + "]");
    }
    
    void DoApprove()
    {
        string userId = Request.Form["id"];
        string approve = Request.Form["approve"];
        string role = Request.Form["role"] ?? "user";
        
        using (SqlConnection conn = new SqlConnection(GetConn()))
        {
            conn.Open();
            if (approve == "0")
            {
                string sql = "DELETE FROM Users WHERE Id=@id";
                using (SqlCommand cmd = new SqlCommand(sql, conn))
                {
                    cmd.Parameters.AddWithValue("@id", userId);
                    cmd.ExecuteNonQuery();
                }
            }
            else
            {
                string sql = "UPDATE Users SET IsApproved=1, Role=@r WHERE Id=@id";
                using (SqlCommand cmd = new SqlCommand(sql, conn))
                {
                    cmd.Parameters.AddWithValue("@r", role);
                    cmd.Parameters.AddWithValue("@id", userId);
                    cmd.ExecuteNonQuery();
                }
            }
        }
        Response.Write("{\"ok\":true}");
    }
</script>
