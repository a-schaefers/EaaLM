module Cart exposing (Item, Model, Msg(..), update, view)

import Html exposing (Html, button, div, text)
import Html.Events exposing (onClick)


type alias Item =
    { name : String
    , price : Int
    , count : Int
    }


type alias Model =
    { items : List Item
    , error : Maybe String
    }


type Msg
    = Add Item
    | Remove String
    | Clear


{-| What the cart costs.
-}
total : List Item -> Int
total items =
    let
        cost item =
            item.price * item.count
    in
    List.sum (List.map cost items)


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        Add item ->
            ( { model | items = item :: model.items }, Cmd.none )

        Remove name ->
            let
                keep item =
                    item.name /= name
            in
            ( { model | items = List.filter keep model.items }
            , Cmd.none
            )

        Clear ->
            ( { model | items = [], error = Nothing }, Cmd.none )


view : Model -> List (Html Msg)
view model =
    [ text (String.fromInt (total model.items))
    , div [] (List.map (\item -> text item.name) model.items)
    , button [ onClick Clear ] [ text "Clear" ]
    ]
