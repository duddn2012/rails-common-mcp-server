class ToolsController < ActionController::API
  before_action :set_tool, only: [ :show, :update, :destroy ]

  # GET /tools
  def index
    tools = Tool.all
    render json: tools
  end

  # GET /tools/:id
  def show
    render json: @tool
  end

  # POST /tools
  def create
    tool = Tool.new(tool_params)

    if tool.save
      # 동적으로 MCP 서버에 tool 추가
      reload_mcp_tools

      render json: tool, status: :created
    else
      render json: { errors: tool.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /tools/:id
  def update
    if @tool.update(tool_params)
      # MCP 서버 tool 목록 갱신
      reload_mcp_tools

      render json: @tool
    else
      render json: { errors: @tool.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /tools/:id
  def destroy
    @tool.destroy
    # MCP 서버 tool 목록 갱신
    reload_mcp_tools

    head :no_content
  end

  # POST /tools/reload
  def reload
    reload_mcp_tools
    render json: { message: "MCP tools reloaded successfully" }
  end

  private

  def set_tool
    @tool = Tool.find(params[:id])
  end

  def tool_params
    params.require(:tool).permit(:name, :description, :tool_type, :enabled, input_schema: {}, output_schema: {}, config: {})
  end

  def reload_mcp_tools
    McpServerManager.reload_tools
  end
end
