"
I am the element holding the drawing of a graph: the elements of its nodes, edges and labels, placed by the `LmBlocGraphBuilder` that made me. I find the element under the mouse through the spatial index of the layout result instead of trying each of my children in turn, and I can show only the elements in a given area.

## Examples

```
LmGraphElement exampleClassBoxes
```

## Design Rationale

- **Picking through the result.** Bloc finds the target of a mouse event by asking every child, from the topmost (`findMouseEventTargetAt:`), which costs one test per node and edge. Only node elements take mouse events in a graph view (hover, double click, drag), so I ask my builder for the innermost node at the point (`LmBlocGraphBuilder>>nodeAt:ifNone:`, an R-tree search of `LmLayoutResult`) and look for the target in its element only. Where no node is, I fall back to Bloc's search, so elements the user gave handlers to (an edge) still get their events.
- **The builder knows where things are.** Node elements may not be at the place of the result (a node dragged alone, a transition playing); the builder knows it and then searches its node elements instead of the index, so I never pick a node that has moved away.

## Usage

1. `LmBlocGraphBuilder>>build` creates me and answers me; the builder then adds and places the elements of the graph in me.
2. A view holding me (`LmZoomPanElement`) sends me `showOnlyIn:` with the area it shows, in my coordinates, after each zoom or pan, and `showAll` when it shows me whole.
3. Bloc sends me `findMouseEventTargetAt:` for each mouse event over me.

## Invariants and Assumptions

- My builder's result is the layout of the elements I hold: I am built and relaid out by that builder only.
"
Class {
	#name : 'LmGraphElement',
	#superclass : 'BlElement',
	#instVars : [
		'builder'
	],
	#category : 'Laymina-Bloc',
	#package : 'Laymina-Bloc'
}

{ #category : 'examples' }
LmGraphElement class >> exampleClassBoxes [
	"The classes of Laymina in a zoom pan view: zoom in (command or control and the wheel) and only the boxes in view are drawn; hovering a box finds it through the spatial index of the layout result."

	<example>
	| space |
	space := BlSpace new.
	space title: 'Laymina: graph element in a zoom pan view'.
	space extent: 800 @ 600.
	space root
		layout: BlFrameLayout new;
		addChild: (LmZoomPanElement instanceOnClassBoxes
			 constraintsDo: [ :c |
				 c horizontal matchParent.
				 c vertical matchParent ];
			 yourself).
	^ space show
]

{ #category : 'accessing' }
LmGraphElement >> builder [

	^ builder
]

{ #category : 'accessing' }
LmGraphElement >> builder: aGraphBuilder [

	builder := aGraphBuilder
]

{ #category : 'event handling' }
LmGraphElement >> findMouseEventTargetAt: aPoint [
	"Answer the deepest element at aPoint, in space coordinates, that takes mouse events: looked for in the element of the innermost node at aPoint (found by my builder, through the index of its result), otherwise as Bloc does."

	| node |
	(builder isNil or: [ self isVisible not ]) ifTrue: [ ^ super findMouseEventTargetAt: aPoint ].
	node := builder nodeAt: (self globalPointToLocal: aPoint) ifNone: [ ^ super findMouseEventTargetAt: aPoint ].
	^ (builder nodeElementFor: node) findMouseEventTargetAt: aPoint
]

{ #category : 'showing' }
LmGraphElement >> showAll [
	"Show the elements of all nodes and edges again."

	builder ifNotNil: [ builder showAll ]
]

{ #category : 'showing' }
LmGraphElement >> showOnlyIn: aRectangle [
	"Show only the elements of the nodes and edges that touch aRectangle, in my coordinates; the others are hidden, not drawn."

	builder ifNotNil: [ builder showOnlyIn: aRectangle ]
]
