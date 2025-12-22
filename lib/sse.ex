# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.SSE do
  @moduledoc """
  Server-Sent Events (SSE) parser and stream handling.

  Parses SSE events from streaming HTTP responses following the W3C EventSource spec.
  Supports the standard event fields: data, event, id, retry.
  """

  @doc """
  Parses SSE events from a chunk of text.

  Returns a list of parsed events and any remaining buffer.

  ## Examples

      iex> AshJsonApiWrapper.SSE.parse_chunk("data: hello\\n\\n", "")
      {[%{data: "hello"}], ""}

      iex> AshJsonApiWrapper.SSE.parse_chunk("data: partial", "")
      {[], "data: partial"}
  """
  def parse_chunk(chunk, buffer) do
    full_text = buffer <> chunk
    lines = String.split(full_text, "\n")

    # The last element might be incomplete
    {complete_lines, remaining} =
      case List.last(lines) do
        "" ->
          {Enum.drop(lines, -1), ""}

        partial ->
          {Enum.drop(lines, -1), partial}
      end

    {events, current_event} = parse_lines(complete_lines)

    # If current_event has data, we need to wait for more
    remaining_buffer =
      if current_event != %{} do
        event_to_buffer(current_event) <> remaining
      else
        remaining
      end

    {events, remaining_buffer}
  end

  @doc """
  Creates a streaming function for use with Req's `:into` option.

  The callback receives each parsed event.

  ## Examples

      Req.post(request,
        url: "/stream",
        into: AshJsonApiWrapper.SSE.stream_into(fn event ->
          IO.inspect(event)
        end)
      )
  """
  def stream_into(callback) when is_function(callback, 1) do
    fn {:data, data}, {req, resp} ->
      buffer = resp.private[:sse_buffer] || ""
      {events, new_buffer} = parse_chunk(data, buffer)

      Enum.each(events, fn event ->
        # Try to decode JSON data
        event = maybe_decode_json(event)
        callback.(event)
      end)

      new_resp = put_in(resp.private[:sse_buffer], new_buffer)
      {:cont, {req, new_resp}}
    end
  end

  @doc """
  Creates a collector that accumulates events into a list.

  Returns the final list of events when the stream completes.
  """
  def collect_events do
    fn {:data, data}, {req, resp} ->
      buffer = resp.private[:sse_buffer] || ""
      events = resp.private[:sse_events] || []
      {new_events, new_buffer} = parse_chunk(data, buffer)

      decoded_events = Enum.map(new_events, &maybe_decode_json/1)

      new_resp =
        resp
        |> put_in([Access.key(:private), :sse_buffer], new_buffer)
        |> put_in([Access.key(:private), :sse_events], events ++ decoded_events)

      {:cont, {req, new_resp}}
    end
  end

  # Parse lines into events
  defp parse_lines(lines) do
    Enum.reduce(lines, {[], %{}}, fn line, {events, current} ->
      cond do
        # Empty line = dispatch event
        line == "" ->
          if current != %{} do
            {[current | events], %{}}
          else
            {events, current}
          end

        # Comment (ignored)
        String.starts_with?(line, ":") ->
          {events, current}

        # Field line
        true ->
          current = parse_field(line, current)
          {events, current}
      end
    end)
    |> then(fn {events, current} -> {Enum.reverse(events), current} end)
  end

  # Parse a single field line
  defp parse_field(line, current) do
    case String.split(line, ":", parts: 2) do
      [field, value] ->
        # Remove leading space from value if present
        value = String.trim_leading(value, " ")

        case field do
          "data" ->
            existing = Map.get(current, :data, "")
            new_data = if existing == "", do: value, else: existing <> "\n" <> value
            Map.put(current, :data, new_data)

          "event" ->
            Map.put(current, :event, value)

          "id" ->
            Map.put(current, :id, value)

          "retry" ->
            case Integer.parse(value) do
              {ms, ""} -> Map.put(current, :retry, ms)
              _ -> current
            end

          _ ->
            # Unknown field, ignore
            current
        end

      [field] ->
        # Field with no value
        case field do
          "data" -> Map.put(current, :data, Map.get(current, :data, "") <> "\n")
          _ -> current
        end
    end
  end

  # Convert partial event back to buffer format
  defp event_to_buffer(event) do
    Enum.map_join(event, "\n", fn {key, value} ->
      "#{key}: #{value}"
    end) <> "\n"
  end

  # Try to decode JSON data
  defp maybe_decode_json(%{data: data} = event) when is_binary(data) do
    case Jason.decode(data) do
      {:ok, decoded} -> Map.put(event, :data, decoded)
      {:error, _} -> event
    end
  end

  defp maybe_decode_json(event), do: event
end
